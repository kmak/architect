import 'package:flutter/material.dart';

import 'node_type.dart';

enum RequestType {
  read(
    label: 'Read',
    color: Color(0xFFFFFFFF),
    responseColor: Color(0xFF81C784),
    cacheHitRate: 0.8,
    spawnWeight: 5,
  ),
  compute(
    label: 'Compute',
    color: Color(0xFFFFAB40),
    responseColor: Color(0xFFFF6D00),
    cacheHitRate: 0.0, // can't cache computation
    spawnWeight: 2,
  ),
  write(
    label: 'Write',
    color: Color(0xFFE040FB),
    responseColor: Color(0xFFAA00FF),
    cacheHitRate: 0.0, // writes bypass cache
    spawnWeight: 1,
  );

  const RequestType({
    required this.label,
    required this.color,
    required this.responseColor,
    required this.cacheHitRate,
    required this.spawnWeight,
  });

  final String label;
  final Color color;
  final Color responseColor;

  /// Probability of a cache hit for this request type.
  final double cacheHitRate;

  /// Relative frequency when spawning (higher = more common).
  final int spawnWeight;

  /// Load multiplier this request type applies to a given node type.
  double loadMultiplier(NodeType nodeType) {
    switch (this) {
      case RequestType.compute:
        // Heavy on servers
        if (nodeType == NodeType.server) return 3.0;
        return 1.0;
      case RequestType.write:
        // Heavy on databases, invalidates cache
        if (nodeType == NodeType.db) return 2.5;
        return 1.0;
      case RequestType.read:
        return 1.0;
    }
  }
}
