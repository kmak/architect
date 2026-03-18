import 'dart:math';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class Player extends CircleComponent with HasGameReference, CollisionCallbacks {
  static const double speed = 200;
  static const double playerRadius = 24;

  Vector2? _target;

  Player()
      : super(
          radius: playerRadius,
          paint: Paint()..color = const Color(0xFF00D4FF),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(CircleHitbox());
  }

  void moveTo(Vector2 target) {
    _target = target;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_target != null) {
      final direction = _target! - position;
      final distance = direction.length;

      if (distance < 2) {
        _target = null;
      } else {
        direction.normalize();
        position += direction * min(speed * dt, distance);
      }
    }
  }
}
