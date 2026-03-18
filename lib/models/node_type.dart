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
    cost: 50,
    capacity: 500,
    latencyMs: 5,
    color: Color(0xFF4FC3F7),
    icon: Icons.alt_route,
  ),
  server(
    label: 'Server',
    cost: 100,
    capacity: 100,
    latencyMs: 50,
    color: Color(0xFF81C784),
    icon: Icons.dns,
  ),
  cache(
    label: 'Cache',
    cost: 75,
    capacity: 1000,
    latencyMs: 2,
    color: Color(0xFFFFD54F),
    icon: Icons.bolt,
  ),
  db(
    label: 'Database',
    cost: 150,
    capacity: 50,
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
