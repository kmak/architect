class Level {
  const Level({
    required this.name,
    required this.description,
    required this.budget,
    required this.spawnRate,
    required this.duration,
    required this.rampUp,
    required this.winCondition,
  });

  final String name;
  final String description;
  final int budget;
  final double spawnRate; // requests per second at full ramp
  final double duration; // seconds
  final double rampUp; // seconds to reach full spawnRate
  final double winCondition; // fraction 0–1

  /// Current spawn rate at a given elapsed time.
  double spawnRateAt(double elapsed) {
    if (elapsed >= rampUp) return spawnRate;
    return spawnRate * (elapsed / rampUp);
  }
}
