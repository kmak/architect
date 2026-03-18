import 'package:flutter/material.dart';

enum NodeType {
  user(
    label: 'Requests',
    cost: 0,
    capacity: double.infinity,
    latencyMs: 0,
    color: Color(0xFFCE93D8),
    icon: Icons.language,
  ),
  lb(
    label: 'Load Balancer',
    cost: 30,
    capacity: 60,
    latencyMs: 5,
    color: Color(0xFF4FC3F7),
    icon: Icons.alt_route,
  ),
  server(
    label: 'Server',
    cost: 80,
    capacity: 15,
    latencyMs: 50,
    color: Color(0xFF81C784),
    icon: Icons.dns,
  ),
  cache(
    label: 'Cache',
    cost: 50,
    capacity: 100,
    latencyMs: 2,
    color: Color(0xFFFFD54F),
    icon: Icons.bolt,
  ),
  db(
    label: 'Database',
    cost: 120,
    capacity: 8,
    latencyMs: 100,
    color: Color(0xFFE57373),
    icon: Icons.storage,
  );

  const NodeType({
    required this.label,
    required this.cost,
    required this.capacity,
    required this.latencyMs,
    required this.color,
    required this.icon,
  });

  final String label;
  final int cost;
  final double capacity;
  final int latencyMs;
  final Color color;
  final IconData icon;
}
