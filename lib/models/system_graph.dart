import 'node_data.dart';
import 'edge_data.dart';

class SystemGraph {
  final Map<String, NodeData> nodes = {};
  final List<EdgeData> edges = [];

  void addNode(NodeData node) {
    nodes[node.id] = node;
  }

  void removeNode(String id) {
    nodes.remove(id);
    edges.removeWhere((e) => e.fromId == id || e.toId == id);
  }

  void addEdge(EdgeData edge) {
    edges.add(edge);
  }

  void removeEdge(String id) {
    edges.removeWhere((e) => e.id == id);
  }

  List<EdgeData> edgesFrom(String nodeId) {
    return edges.where((e) => e.fromId == nodeId).toList();
  }

  /// Active (non-draining) outgoing edges — used for routing new packets.
  List<EdgeData> activeEdgesFrom(String nodeId) {
    return edges.where((e) => e.fromId == nodeId && !e.draining).toList();
  }

  List<EdgeData> edgesTo(String nodeId) {
    return edges.where((e) => e.toId == nodeId).toList();
  }

  List<NodeData> childrenOf(String nodeId) {
    return edgesFrom(nodeId)
        .map((e) => nodes[e.toId])
        .whereType<NodeData>()
        .toList();
  }

  int get totalCost => nodes.values.fold(0, (sum, n) => sum + n.cost);
}
