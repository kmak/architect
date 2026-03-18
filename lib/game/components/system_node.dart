import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';

import '../../models/constants.dart';
import '../../models/node_data.dart';
import '../../models/node_type.dart';
import '../architect_game.dart';

class SystemNode extends PositionComponent
    with DragCallbacks, HasGameReference<ArchitectGame> {
  /// Extra padding on each side to make ports clickable.
  static const double _portPad = 12;

  SystemNode({required this.data})
      : super(
          size: Vector2(
            GameConstants.nodeWidth + _portPad * 2,
            GameConstants.nodeHeight,
          ),
          anchor: Anchor.center,
        );

  final NodeData data;

  /// Port centers in local coordinates (within the padded component).
  Vector2 get outputPort =>
      Vector2(size.x - _portPad / 2, GameConstants.nodeHeight / 2);
  Vector2 get inputPort => Vector2(_portPad / 2, GameConstants.nodeHeight / 2);

  /// Port centers in world coordinates.
  Vector2 get outputPortWorld => position + outputPort - size / 2;
  Vector2 get inputPortWorld => position + inputPort - size / 2;

  bool _dragging = false;

  @override
  void onMount() {
    super.onMount();
    position = data.position.clone();
  }

  // -- Drag to move node --
  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    final localPos = event.localPosition;
    if ((localPos - outputPort).length < GameConstants.portRadius * 3) {
      game.startEdgeDrag(data.id, outputPortWorld);
      return;
    }
    if (data.locked) return;
    _dragging = true;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (_dragging) {
      position += event.localDelta;
      data.position.setFrom(position);
    } else {
      game.updateEdgeDrag(event.canvasEndPosition);
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (_dragging) {
      _dragging = false;
    } else {
      game.endEdgeDrag();
    }
  }

  // -- Rendering --
  @override
  void render(Canvas canvas) {
    final nw = GameConstants.nodeWidth.toDouble();
    final h = size.y;

    // Health-tinted border color
    final healthColor = Color.lerp(
      const Color(0xFFE57373),
      data.type.color,
      data.health,
    )!;

    // Circle background — centered in the padded area
    final center = Offset(size.x / 2, h / 2);
    final radius = nw / 2 - 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = data.type.color.withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = healthColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Symbol
    final symbolTp = TextPainter(
      text: TextSpan(
        text: data.type.symbol,
        style: TextStyle(
          color: data.type.color,
          fontSize: 22,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    symbolTp.paint(
      canvas,
      Offset(size.x / 2 - symbolTp.width / 2, h / 2 - symbolTp.height / 2 - 2),
    );

    // Queue indicator — small bar below the symbol showing load
    final isFinite = data.type.capacity != double.infinity;
    if (isFinite && data.currentLoad > 0) {
      final fill = (data.currentLoad / data.type.capacity).clamp(0.0, 1.0);
      final barW = nw * 0.6;
      final barX = (size.x - barW) / 2;
      final barY = h - 10.0;
      // Background
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barX, barY, barW, 4),
          const Radius.circular(2),
        ),
        Paint()..color = Colors.black12,
      );
      // Fill
      final fillColor =
          fill > 0.8 ? const Color(0xFFE57373) : data.type.color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barX, barY, barW * fill, 4),
          const Radius.circular(2),
        ),
        Paint()..color = fillColor.withValues(alpha: 0.7),
      );
    }

    // Cache warmth arc for cache nodes
    if (data.type == NodeType.cache) {
      final warmth = data.averageCacheWarmth;
      if (warmth > 0) {
        final arcPaint = Paint()
          ..color = const Color(0xFFFFD54F).withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius - 1),
          -1.5708, // start at top (-π/2)
          warmth * 6.2832, // sweep (warmth × 2π)
          false,
          arcPaint,
        );
      }
    }

    // Queued requests — dots that grow as they wait
    if (data.queue.isNotEmpty) {
      final queueCount = data.queue.length;
      for (int i = 0; i < queueCount && i < 12; i++) {
        final req = data.queue[i];
        final t = (req.waitTime / GameConstants.queueTimeout).clamp(0.0, 1.0);
        // Grow from 3px to 8px, fade from yellow to red
        final dotRadius = 3.0 + t * 5.0;
        final dotColor = Color.lerp(
          req.type.color,
          const Color(0xFFFF1744),
          t,
        )!;
        // Spread around the top of the node
        final angle = -1.5708 + (i - queueCount / 2) * 0.4;
        final orbitRadius = radius + dotRadius + 4;
        final dx = center.dx + orbitRadius * cos(angle);
        final dy = center.dy + orbitRadius * sin(angle);
        canvas.drawCircle(
          Offset(dx, dy),
          dotRadius,
          Paint()..color = dotColor,
        );
      }
    }

    // Ports — drawn at port positions within padded area
    final portPaint = Paint()..color = Colors.black26;
    canvas.drawCircle(
      Offset(inputPort.x, h / 2),
      GameConstants.portRadius,
      portPaint,
    );
    canvas.drawCircle(
      Offset(outputPort.x, h / 2),
      GameConstants.portRadius,
      portPaint,
    );
  }
}
