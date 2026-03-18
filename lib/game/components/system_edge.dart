import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/constants.dart';
import '../../models/edge_data.dart';
import '../architect_game.dart';
import 'system_node.dart';

class SystemEdge extends Component with HasGameReference<ArchitectGame> {
  SystemEdge({required this.data});

  final EdgeData data;

  SystemNode? get _from => game.nodeComponents[data.fromId];
  SystemNode? get _to => game.nodeComponents[data.toId];

  /// Get a point along the bezier curve at [t] (0–1).
  Vector2 pointAt(double t) {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return Vector2.zero();

    final start = from.outputPortWorld;
    final end = to.inputPortWorld;
    final control = Vector2(
      (start.x + end.x) / 2 + (end.y - start.y) * 0.2,
      (start.y + end.y) / 2 - (end.x - start.x) * 0.2,
    );

    final u = 1 - t;
    return Vector2(
      u * u * start.x + 2 * u * t * control.x + t * t * end.x,
      u * u * start.y + 2 * u * t * control.y + t * t * end.y,
    );
  }

  /// Minimum distance from a point to the bezier curve (sampled).
  double distanceTo(Vector2 point) {
    double minDist = double.infinity;
    for (int i = 0; i <= 20; i++) {
      final p = pointAt(i / 20);
      final d = (p - point).length;
      if (d < minDist) minDist = d;
    }
    return minDist;
  }

  @override
  void render(Canvas canvas) {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return;

    final start = from.outputPortWorld;
    final end = to.inputPortWorld;
    final control = Vector2(
      (start.x + end.x) / 2 + (end.y - start.y) * 0.2,
      (start.y + end.y) / 2 - (end.x - start.x) * 0.2,
    );

    final path = Path()
      ..moveTo(start.x, start.y)
      ..quadraticBezierTo(control.x, control.y, end.x, end.y);

    final paint = Paint()
      ..color = data.draining
          ? const Color(0x44FF5252)
          : GameConstants.edgeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(path, paint);

    // Arrowhead at the end
    final arrowSize = 8.0;
    final tangent = (end - control).normalized();
    final perp = Vector2(-tangent.y, tangent.x);
    final p1 = end - tangent * arrowSize + perp * arrowSize * 0.5;
    final p2 = end - tangent * arrowSize - perp * arrowSize * 0.5;
    final arrowPath = Path()
      ..moveTo(end.x, end.y)
      ..lineTo(p1.x, p1.y)
      ..lineTo(p2.x, p2.y)
      ..close();
    canvas.drawPath(arrowPath, Paint()..color = GameConstants.edgeColor);

    // Draw request packets (colored by request type, forward)
    for (final pkt in data.packets) {
      final pos = pointAt(pkt.progress);
      canvas.drawCircle(
        Offset(pos.x, pos.y),
        GameConstants.packetRadius,
        Paint()..color = pkt.type.color,
      );
    }

    // Draw response packets (colored by request type, backward)
    for (final pkt in data.responses) {
      final pos = pointAt(1.0 - pkt.progress); // reverse direction
      canvas.drawCircle(
        Offset(pos.x, pos.y),
        GameConstants.packetRadius,
        Paint()..color = pkt.type.responseColor,
      );
    }
  }
}
