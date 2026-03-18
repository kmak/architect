import 'dart:math';

import '../models/constants.dart';
import '../models/edge_data.dart';
import '../models/node_data.dart';
import '../models/node_type.dart';
import '../models/request_type.dart';
import '../models/system_graph.dart';
import '../models/level.dart';

class SimulationState {
  double elapsed = 0;
  int totalSpawned = 0;
  int totalDelivered = 0;
  int totalDropped = 0;
  bool running = false;
  bool paused = false;
  bool finished = false;
  bool slaBreached = false;
  double speed = 1.0;

  int get totalResolved => totalDelivered + totalDropped;

  double get successRate =>
      totalResolved == 0 ? 1.0 : totalDelivered / totalResolved;

  int get score => totalDelivered;
}

/// Tracks a response traveling back through the path the request took.
class _InFlightResponse {
  _InFlightResponse(this.returnPath, this.type);

  final List<String> returnPath;
  final RequestType type;
}

class SimulationEngine {
  SimulationEngine({required this.graph, required this.level});

  final SystemGraph graph;
  final Level level;
  final SimulationState state = SimulationState();
  final Random _rng = Random();

  double _spawnAccumulator = 0;

  final Map<String, int> _rrCounters = {};
  final List<_InFlightResponse> _pendingResponses = [];

  /// Weighted list for picking random request types.
  late final List<RequestType> _weightedTypes = _buildWeightedTypes();

  List<RequestType> _buildWeightedTypes() {
    final list = <RequestType>[];
    for (final type in RequestType.values) {
      for (int i = 0; i < type.spawnWeight; i++) {
        list.add(type);
      }
    }
    return list;
  }

  RequestType _randomRequestType() {
    return _weightedTypes[_rng.nextInt(_weightedTypes.length)];
  }

  void start() {
    state.running = true;
    state.elapsed = 0;
    state.totalSpawned = 0;
    state.totalDelivered = 0;
    state.totalDropped = 0;
    state.finished = false;
    state.paused = false;
    state.slaBreached = false;
    _spawnAccumulator = 0;
    _rrCounters.clear();
    _pendingResponses.clear();

    for (final node in graph.nodes.values) {
      node.currentLoad = 0;
      node.health = 1.0;
      node.queue.clear();
    }
    for (final edge in graph.edges) {
      edge.packets.clear();
      edge.responses.clear();
    }
  }

  void stop() {
    state.running = false;
    state.paused = false;
  }

  void pause() {
    state.running = false;
    state.paused = true;
  }

  void resume() {
    state.running = true;
    state.paused = false;
  }

  void update(double dt) {
    if (!state.running || state.finished) return;

    final effectiveDt = dt * state.speed;
    state.elapsed += effectiveDt;

    // SLA breach = immediate failure
    if (state.totalSpawned > 10 && state.successRate < level.slaThreshold) {
      state.finished = true;
      state.running = false;
      state.slaBreached = true;
      return;
    }

    if (state.elapsed >= level.duration) {
      state.finished = true;
      state.running = false;
      return;
    }

    _resetLoads();
    _spawnPackets(effectiveDt);
    _movePackets(effectiveDt);
    _processQueues(effectiveDt);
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

    final entryNodes = graph.nodes.values.where((n) {
      return n.type == NodeType.user;
    }).toList();

    if (entryNodes.isEmpty) {
      final count = _spawnAccumulator.floor();
      _spawnAccumulator -= count;
      state.totalSpawned += count;
      state.totalDropped += count;
      return;
    }

    while (_spawnAccumulator >= 1) {
      _spawnAccumulator -= 1;
      state.totalSpawned += 1;

      final entry = entryNodes[_rng.nextInt(entryNodes.length)];
      final reqType = _randomRequestType();
      _injectRequest(entry.id, [], reqType);
    }
  }

  void _injectRequest(String nodeId, List<String> path, RequestType reqType) {
    final node = graph.nodes[nodeId];
    if (node == null) return;

    final outEdges = graph.activeEdgesFrom(nodeId);
    if (outEdges.isEmpty) {
      if (node.type == NodeType.db || node.type == NodeType.cache) {
        _startResponse(path, reqType);
      } else {
        state.totalDropped += 1;
      }
      return;
    }

    // Queue request if node is overloaded
    if (node.isOverloaded) {
      node.queue.add(QueuedRequest(type: reqType, path: path));
      return;
    }

    // Cache logic: warmth-based hit rate, writes invalidate
    if (node.type == NodeType.cache) {
      if (reqType == RequestType.write) {
        // Writes invalidate the cache
        for (final rt in RequestType.values) {
          node.cacheWarmth[rt] =
              (node.cacheWarmth[rt]! - GameConstants.cacheInvalidateRate)
                  .clamp(0.0, 1.0);
        }
        // Writes pass through to DB
      } else {
        final warmth = node.cacheWarmth[reqType]!;
        final effectiveHitRate = reqType.cacheHitRate * warmth;

        // Warm up the cache for this request type
        node.cacheWarmth[reqType] =
            (warmth + GameConstants.cacheWarmRate).clamp(0.0, 1.0);

        if (_rng.nextDouble() < effectiveHitRate) {
          _startResponse(path, reqType);
          return;
        }
        // Cache miss — falls through to forward to next node
      }
    }

    final edge = _pickEdge(nodeId, outEdges);
    edge.packets.add(Packet(reqType, 0.0));
    _pendingResponses.add(_InFlightResponse([...path, edge.id], reqType));
  }

  void _startResponse(List<String> path, RequestType reqType) {
    if (path.isEmpty) {
      state.totalDelivered += 1;
      return;
    }
    final edgeId = path.last;
    final edge = graph.edges.where((e) => e.id == edgeId).firstOrNull;
    if (edge == null) {
      state.totalDropped += 1;
      return;
    }
    edge.responses.add(Packet(reqType, 0.0));
    _pendingResponses.add(_InFlightResponse(path, reqType));
  }

  EdgeData _pickEdge(String nodeId, List<EdgeData> edges) {
    final node = graph.nodes[nodeId];
    if (node?.type == NodeType.lb) {
      final counter = _rrCounters[nodeId] ?? 0;
      _rrCounters[nodeId] = counter + 1;
      return edges[counter % edges.length];
    }
    return edges[_rng.nextInt(edges.length)];
  }

  void _movePackets(double dt) {
    for (final edge in graph.edges) {
      // Move request packets forward
      final arrivedRequests = <int>[];
      for (int i = 0; i < edge.packets.length; i++) {
        edge.packets[i].progress += GameConstants.packetSpeed * dt;
        if (edge.packets[i].progress >= 1.0) {
          arrivedRequests.add(i);
        }
      }

      // Count load on destination node (weighted by request type)
      final toNode = graph.nodes[edge.toId];
      if (toNode != null) {
        for (final pkt in edge.packets) {
          toNode.currentLoad +=
              pkt.type.loadMultiplier(toNode.type) * GameConstants.packetSpeed * dt;
        }
      }

      for (final i in arrivedRequests.reversed) {
        final pkt = edge.packets.removeAt(i);
        final pendingIdx = _pendingResponses.indexWhere(
          (r) => r.returnPath.isNotEmpty && r.returnPath.last == edge.id && r.type == pkt.type,
        );
        if (pendingIdx >= 0) {
          final pending = _pendingResponses.removeAt(pendingIdx);
          _injectRequest(edge.toId, pending.returnPath, pkt.type);
        } else {
          _injectRequest(edge.toId, [edge.id], pkt.type);
        }
      }

      // Move response packets backward
      final arrivedResponses = <int>[];
      for (int i = 0; i < edge.responses.length; i++) {
        edge.responses[i].progress += GameConstants.packetSpeed * dt;
        if (edge.responses[i].progress >= 1.0) {
          arrivedResponses.add(i);
        }
      }

      for (final i in arrivedResponses.reversed) {
        final pkt = edge.responses.removeAt(i);
        final pendingIdx = _pendingResponses.indexWhere(
          (r) => r.returnPath.isNotEmpty && r.returnPath.last == edge.id && r.type == pkt.type,
        );
        if (pendingIdx >= 0) {
          final pending = _pendingResponses.removeAt(pendingIdx);
          final remaining = pending.returnPath.sublist(0, pending.returnPath.length - 1);
          if (remaining.isEmpty) {
            state.totalDelivered += 1;
          } else {
            final nextEdgeId = remaining.last;
            final nextEdge =
                graph.edges.where((e) => e.id == nextEdgeId).firstOrNull;
            if (nextEdge != null) {
              nextEdge.responses.add(Packet(pkt.type, 0.0));
              _pendingResponses.add(_InFlightResponse(remaining, pkt.type));
            } else {
              state.totalDropped += 1;
            }
          }
        } else {
          state.totalDelivered += 1;
        }
      }
    }
  }

  void _processQueues(double dt) {
    for (final node in graph.nodes.values) {
      if (node.queue.isEmpty) continue;

      // Age all queued requests
      for (final req in node.queue) {
        req.waitTime += dt;
      }

      // Burst requests that have waited too long
      final burst = node.queue
          .where((r) => r.waitTime >= GameConstants.queueTimeout)
          .toList();
      for (final req in burst) {
        node.queue.remove(req);
        state.totalDropped += 1;
      }

      // Process queued requests if node has capacity
      while (node.queue.isNotEmpty && !node.isOverloaded) {
        final req = node.queue.removeAt(0);
        _injectRequest(node.id, req.path, req.type);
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
