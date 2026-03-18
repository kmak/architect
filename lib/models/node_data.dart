import 'package:flame/components.dart';

import 'node_type.dart';
import 'request_type.dart';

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

  /// Cache warmth per request type (0.0 = cold, 1.0 = fully warm).
  /// Only meaningful for cache nodes.
  final Map<RequestType, double> cacheWarmth = {
    for (final rt in RequestType.values) rt: 0.0,
  };

  int get cost => type.cost;
  bool get isOverloaded => currentLoad > type.capacity;
  bool get isDroppingPackets => health < 0.25;

  /// Overall cache warmth for display (average across request types).
  double get averageCacheWarmth {
    if (cacheWarmth.isEmpty) return 0;
    return cacheWarmth.values.fold(0.0, (a, b) => a + b) / cacheWarmth.length;
  }
}
