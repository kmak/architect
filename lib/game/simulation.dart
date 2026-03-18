import 'dart:math';

import '../models/constants.dart';
import '../models/edge_data.dart';
import '../models/node_type.dart';
import '../models/system_graph.dart';
import '../models/level.dart';

class SimulationState {
  double elapsed = 0;
  int totalSpawned = 0;
  int totalDelivered = 0;
  int totalDropped = 0;
  bool running = false;
  bool finished = false;
  bool won = false;
  double speed = 1.0;

  double get successRate =>
      totalSpawned == 0 ? 1.0 : totalDelivered / totalSpawned;
}

class SimulationEngine {
  SimulationEngine({required this.graph, required this.level});

  final SystemGraph graph;
  final Level level;
  final SimulationState state = SimulationState();
  final Random _rng = Random();

  double _spawnAccumulator = 0;

  /// Round-robin counters per node for load balancer distribution.
  final Map<String, int> _rrCounters = {};

  void start() {
    state.running = true;
    state.elapsed = 0;
    state.totalSpawned = 0;
    state.totalDelivered = 0;
    state.totalDropped = 0;
    state.finished = false;
    state.won = false;
    _spawnAccumulator = 0;
    _rrCounters.clear();

    // Reset node state
    for (final node in graph.nodes.values) {
      node.currentLoad = 0;
      node.health = 1.0;
    }
    // Clear packets
    for (final edge in graph.edges) {
      edge.packets.clear();
    }
  }

  void stop() {
    state.running = false;
  }

  void update(double dt) {
    if (!state.running || state.finished) return;

    final effectiveDt = dt * state.speed;
    state.elapsed += effectiveDt;

    // Check if simulation time is up
    if (state.elapsed >= level.duration) {
      state.finished = true;
      state.running = false;
      state.won = state.successRate >= level.winCondition;
      return;
    }

    _resetLoads();
    _spawnPackets(effectiveDt);
    _movePackets(effectiveDt);
    _updateHealth(effectiveDt);
  }

  void _resetLoads() {
    for (final node in graph.nodes.values) {
      node.currentLoad = 0;
    }
  }

  void _spawnPackets(double dt) {
    final rate = level.spawnRateAt(state.elapsed);
    _spawnAccumulator += rate * dt;

    // Find entry nodes (nodes with no incoming edges)
    final entryNodes = graph.nodes.values.where((n) {
      return graph.edgesTo(n.id).isEmpty;
    }).toList();

    if (entryNodes.isEmpty) {
      // No entry points — all packets are dropped
      final count = _spawnAccumulator.floor();
      _spawnAccumulator -= count;
      state.totalSpawned += count;
      state.totalDropped += count;
      return;
    }

    while (_spawnAccumulator >= 1) {
      _spawnAccumulator -= 1;
      state.totalSpawned += 1;

      // Pick a random entry node and inject a packet on its first outgoing edge
      final entry = entryNodes[_rng.nextInt(entryNodes.length)];
      _injectPacketFromNode(entry.id);
    }
  }

  void _injectPacketFromNode(String nodeId) {
    final node = graph.nodes[nodeId];
    if (node == null) return;

    final outEdges = graph.edgesFrom(nodeId);
    if (outEdges.isEmpty) {
      // Terminal node — packet is delivered
      if (node.type == NodeType.db || node.type == NodeType.cache) {
        state.totalDelivered += 1;
      } else {
        // Dead end — packet dropped
        state.totalDropped += 1;
      }
      return;
    }

    // Check if node is dropping packets
    if (node.isDroppingPackets) {
      state.totalDropped += 1;
      return;
    }

    // Cache hit — absorb 80% of requests
    if (node.type == NodeType.cache && _rng.nextDouble() < GameConstants.cacheHitRate) {
      state.totalDelivered += 1;
      return;
    }

    // Route to a child edge
    final edge = _pickEdge(nodeId, outEdges);
    edge.packets.add(0.0);
  }

  EdgeData _pickEdge(String nodeId, List<EdgeData> edges) {
    final node = graph.nodes[nodeId];
    if (node?.type == NodeType.lb) {
      // Round-robin for load balancers
      final counter = _rrCounters[nodeId] ?? 0;
      _rrCounters[nodeId] = counter + 1;
      return edges[counter % edges.length];
    }
    return edges[_rng.nextInt(edges.length)];
  }

  void _movePackets(double dt) {
    for (final edge in graph.edges) {
      final toRemove = <int>[];
      for (int i = 0; i < edge.packets.length; i++) {
        edge.packets[i] += GameConstants.packetSpeed * dt;
        if (edge.packets[i] >= 1.0) {
          toRemove.add(i);
        }
      }

      // Count load on destination node
      final toNode = graph.nodes[edge.toId];
      if (toNode != null) {
        toNode.currentLoad += edge.packets.length * GameConstants.packetSpeed;
      }

      // Remove arrived packets and inject into next node
      for (final i in toRemove.reversed) {
        edge.packets.removeAt(i);
        _injectPacketFromNode(edge.toId);
      }
    }
  }

  void _updateHealth(double dt) {
    for (final node in graph.nodes.values) {
      if (node.isOverloaded) {
        node.health =
            (node.health - GameConstants.healthDecayRate * dt).clamp(0.0, 1.0);
      } else {
        node.health =
            (node.health + GameConstants.healthRecoveryRate * dt).clamp(0.0, 1.0);
      }
    }
  }
}
