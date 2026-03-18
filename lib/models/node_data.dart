import 'package:flame/components.dart';

import 'node_type.dart';

class NodeData {
  NodeData({
    required this.id,
    required this.type,
    required this.position,
    this.locked = false,
  });

  final String id;
  final NodeType type;
  final bool locked;
  Vector2 position;
  double currentLoad = 0;
  double health = 1.0;

  int get cost => type.cost;
  bool get isOverloaded => currentLoad > type.capacity;
  bool get isDroppingPackets => health < 0.25;
}
