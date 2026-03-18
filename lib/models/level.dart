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
    required this.spawnRate,
    required this.duration,
    required this.rampUp,
    required this.slaThreshold,
    this.fixedNodes = const [],
  });

  final String name;
  final String description;
  final int budget;
  final double spawnRate;
  final double duration;
  final double rampUp;
  final double slaThreshold; // drop below this = failure
  final List<FixedNode> fixedNodes;

  /// Current spawn rate at a given elapsed time.
  double spawnRateAt(double elapsed) {
    if (elapsed >= rampUp) return spawnRate;
    return spawnRate * (elapsed / rampUp);
  }
}
