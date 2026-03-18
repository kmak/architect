import 'node_type.dart';

/// A node placed on the canvas when the level loads.
class FixedNode {
  const FixedNode({
    required this.type,
    required this.x,
    required this.y,
    this.locked = true,
  });

  final NodeType type;
  final double x;
  final double y;
  final bool locked; // locked nodes can't be moved or deleted
}

class Level {
  const Level({
    required this.name,
    required this.description,
    required this.budget,
    required this.startRate,
    required this.endRate,
    required this.duration,
    required this.slaThreshold,
    this.fixedNodes = const [],
  });

  final String name;
  final String description;
  final int budget;
  final double startRate; // requests/s at t=0
  final double endRate; // requests/s at t=duration
  final double duration;
  final double slaThreshold;
  final List<FixedNode> fixedNodes;

  /// Spawn rate increases continuously from startRate to endRate.
  double spawnRateAt(double elapsed) {
    final t = (elapsed / duration).clamp(0.0, 1.0);
    return startRate + (endRate - startRate) * t;
  }
}
