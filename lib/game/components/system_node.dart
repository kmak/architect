import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';

import '../../models/constants.dart';
import '../../models/node_data.dart';
import '../architect_game.dart';

class SystemNode extends PositionComponent
    with DragCallbacks, HasGameReference<ArchitectGame> {
  SystemNode({required this.data})
      : super(
          size: Vector2(GameConstants.nodeWidth, GameConstants.nodeHeight),
          anchor: Anchor.center,
        );

  final NodeData data;

  /// Port centers in local coordinates.
  Vector2 get outputPort =>
      Vector2(GameConstants.nodeWidth, GameConstants.nodeHeight / 2);
  Vector2 get inputPort => Vector2(0, GameConstants.nodeHeight / 2);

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
    // If drag starts near the output port, let the game handle edge creation.
    final localPos = event.localPosition;
    if ((localPos - outputPort).length < GameConstants.portRadius * 3) {
      game.startEdgeDrag(data.id, outputPortWorld);
      return;
    }
    if (data.locked) return; // locked nodes can't be moved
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
    final rect = size.toRect();

    // Background fill
    final bgPaint = Paint()..color = data.type.color.withValues(alpha: 0.15);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(12));
    canvas.drawRRect(rrect, bgPaint);

    // Border — tinted by health: green → yellow → red
    final healthColor = Color.lerp(
      const Color(0xFFE57373),
      const Color(0xFF81C784),
      data.health,
    )!;
    final borderPaint = Paint()
      ..color = healthColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(rrect, borderPaint);

    // Label
    final tp = TextPainter(
      text: TextSpan(
        text: data.type.label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: GameConstants.nodeWidth - 16);
    tp.paint(canvas, Offset((size.x - tp.width) / 2, 12));

    // Capacity / latency stats
    final isFinite = data.type.capacity != double.infinity;
    final statsText = isFinite
        ? '${data.type.capacity.toInt()} req/s  ${data.type.latencyMs}ms'
        : '';
    if (statsText.isNotEmpty) {
      final statsTp = TextPainter(
        text: TextSpan(
          text: statsText,
          style: const TextStyle(
            color: Colors.white38,
            fontSize: 9,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout(maxWidth: GameConstants.nodeWidth - 8);
      statsTp.paint(canvas, Offset((size.x - statsTp.width) / 2, 28));
    }

    // Live load number
    final loadText = '${data.currentLoad.toStringAsFixed(0)}'
        '${isFinite ? ' / ${data.type.capacity.toInt()}' : ''}';
    final loadColor = data.isOverloaded
        ? const Color(0xFFE57373)
        : Colors.white60;
    final loadTp = TextPainter(
      text: TextSpan(
        text: loadText,
        style: TextStyle(
          color: loadColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: GameConstants.nodeWidth - 8);
    loadTp.paint(canvas, Offset((size.x - loadTp.width) / 2, 42));

    // Load bar
    final barY = size.y - 14.0;
    final barWidth = size.x - 16;
    final barRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, barY, barWidth, 6),
      const Radius.circular(3),
    );
    canvas.drawRRect(barRect, Paint()..color = Colors.white12);
    if (isFinite) {
      final fill = (data.currentLoad / data.type.capacity).clamp(0.0, 1.0);
      final fillColor =
          fill > 0.8 ? const Color(0xFFE57373) : const Color(0xFF81C784);
      final fillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(8, barY, barWidth * fill, 6),
        const Radius.circular(3),
      );
      canvas.drawRRect(fillRect, Paint()..color = fillColor);
    }

    // Ports — small circles on left and right edges
    final portPaint = Paint()..color = Colors.white38;
    canvas.drawCircle(
      Offset(0, size.y / 2),
      GameConstants.portRadius,
      portPaint,
    );
    canvas.drawCircle(
      Offset(size.x, size.y / 2),
      GameConstants.portRadius,
      portPaint,
    );
  }
}
