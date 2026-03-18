import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../models/constants.dart';
import '../models/edge_data.dart';
import '../models/level.dart';
import '../models/levels.dart';
import '../models/node_data.dart';
import '../models/node_type.dart';
import '../models/system_graph.dart';
import 'components/system_edge.dart';
import 'components/system_node.dart';
import 'simulation.dart';

class ArchitectGame extends FlameGame
    with TapCallbacks, HasCollisionDetection, DragCallbacks {
  final SystemGraph graph = SystemGraph();
  Level currentLevel = level1;
  late SimulationEngine simulation =
      SimulationEngine(graph: graph, level: currentLevel);

  /// Lookup for node components by node ID.
  final Map<String, SystemNode> nodeComponents = {};

  /// Edge components by edge ID.
  final Map<String, SystemEdge> edgeComponents = {};

  /// Callback to notify Flutter overlay of state changes.
  VoidCallback? onStateChanged;

  // -- Edge drag state --
  String? _edgeDragFromId;
  Vector2? _edgeDragEnd;

  int _nextId = 0;
  String _genId() => 'n${_nextId++}';

  @override
  Color backgroundColor() => GameConstants.canvasBackground;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _loadLevel(currentLevel);
  }

  void _loadLevel(Level level) {
    for (final fixed in level.fixedNodes) {
      final id = _genId();
      final data = NodeData(
        id: id,
        type: fixed.type,
        position: Vector2(fixed.x, fixed.y),
        locked: fixed.locked,
      );
      graph.addNode(data);
      final component = SystemNode(data: data);
      nodeComponents[id] = component;
      add(component);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    simulation.update(dt);
    _cleanupDrainedEdges();
    onStateChanged?.call();
  }

  void _cleanupDrainedEdges() {
    final toRemove = graph.edges
        .where((e) => e.draining && e.isEmpty)
        .map((e) => e.id)
        .toList();
    for (final id in toRemove) {
      graph.removeEdge(id);
      final comp = edgeComponents.remove(id);
      comp?.removeFromParent();
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    // Tap on an edge to remove it (only when not simulating)
    if (isSimulating) return;

    // Don't remove edges if tapping near a node's port
    for (final node in nodeComponents.values) {
      if ((node.outputPortWorld - event.canvasPosition).length <
              GameConstants.portRadius * 4 ||
          (node.inputPortWorld - event.canvasPosition).length <
              GameConstants.portRadius * 4) {
        return;
      }
    }

    const hitThreshold = 12.0;
    SystemEdge? closest;
    double closestDist = double.infinity;

    for (final edge in edgeComponents.values) {
      final dist = edge.distanceTo(event.canvasPosition);
      if (dist < closestDist) {
        closestDist = dist;
        closest = edge;
      }
    }

    if (closest != null && closestDist < hitThreshold) {
      removeEdgeById(closest.data.id);
    }
  }

  // -- Public API for Flutter overlay --

  bool get isSimulating => simulation.state.running;
  SimulationState get simState => simulation.state;

  int get budgetRemaining => currentLevel.budget - graph.totalCost;

  void toggleSimulation() {
    if (simulation.state.running) {
      simulation.stop();
    } else if (simulation.state.paused) {
      simulation.resume();
    } else {
      if (simulation.state.finished) {
        simulation = SimulationEngine(graph: graph, level: currentLevel);
      }
      simulation.start();
    }
    onStateChanged?.call();
  }

  void pauseSimulation() {
    if (simulation.state.running) {
      simulation.pause();
    }
    onStateChanged?.call();
  }

  void resetSimulation() {
    simulation.stop();
    simulation = SimulationEngine(graph: graph, level: currentLevel);
    for (final node in graph.nodes.values) {
      node.currentLoad = 0;
      node.health = 1.0;
    }
    for (final edge in graph.edges) {
      edge.packets.clear();
    }
    onStateChanged?.call();
  }

  void setSpeed(double speed) {
    simulation.state.speed = speed;
    onStateChanged?.call();
  }

  // -- Node management --

  void addNodeAtPosition(NodeType type, Vector2 position) {
    if (type.cost > budgetRemaining) return;

    final id = _genId();
    final data = NodeData(id: id, type: type, position: position);
    graph.addNode(data);

    final component = SystemNode(data: data);
    nodeComponents[id] = component;
    add(component);
    onStateChanged?.call();
  }

  void removeEdgeById(String id) {
    final edge = graph.edges.where((e) => e.id == id).firstOrNull;
    if (edge == null) return;

    if (edge.isEmpty) {
      // No in-flight packets — remove immediately
      graph.removeEdge(id);
      final comp = edgeComponents.remove(id);
      comp?.removeFromParent();
    } else {
      // Mark as draining — will be cleaned up once packets finish
      edge.draining = true;
    }
    onStateChanged?.call();
  }

  void removeNodeById(String id) {
    // Remove associated edges first
    final edgesToRemove =
        graph.edges.where((e) => e.fromId == id || e.toId == id).toList();
    for (final edge in edgesToRemove) {
      final comp = edgeComponents.remove(edge.id);
      comp?.removeFromParent();
    }
    graph.removeNode(id);

    final comp = nodeComponents.remove(id);
    comp?.removeFromParent();
    onStateChanged?.call();
  }

  // -- Edge drag-to-connect --

  void startEdgeDrag(String fromId, Vector2 startPos) {
    _edgeDragFromId = fromId;
    _edgeDragEnd = startPos;
  }

  void updateEdgeDrag(Vector2 pos) {
    _edgeDragEnd = pos;
  }

  void endEdgeDrag() {
    if (_edgeDragFromId == null || _edgeDragEnd == null) return;

    // Find if we released on a node's input port
    for (final entry in nodeComponents.entries) {
      if (entry.key == _edgeDragFromId) continue;
      final node = entry.value;
      final dist = (node.inputPortWorld - _edgeDragEnd!).length;
      if (dist < GameConstants.portRadius * 4) {
        _createEdge(_edgeDragFromId!, entry.key);
        break;
      }
    }

    _edgeDragFromId = null;
    _edgeDragEnd = null;
  }

  void _createEdge(String fromId, String toId) {
    // Don't create duplicate edges
    final exists = graph.edges.any((e) => e.fromId == fromId && e.toId == toId);
    if (exists) return;

    final id = 'e${_nextId++}';
    final data = EdgeData(id: id, fromId: fromId, toId: toId);
    graph.addEdge(data);

    final component = SystemEdge(data: data);
    edgeComponents[id] = component;
    add(component);
    onStateChanged?.call();
  }

  // -- Render the drag-in-progress line --

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (_edgeDragFromId != null && _edgeDragEnd != null) {
      final fromNode = nodeComponents[_edgeDragFromId];
      if (fromNode != null) {
        final start = fromNode.outputPortWorld;
        final end = _edgeDragEnd!;
        final paint = Paint()
          ..color = GameConstants.edgeDragColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(start.x, start.y),
          Offset(end.x, end.y),
          paint,
        );
      }
    }
  }
}
