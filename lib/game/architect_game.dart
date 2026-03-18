import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'components/player.dart';

class ArchitectGame extends FlameGame with TapCallbacks, HasCollisionDetection {
  late Player player;

  @override
  Color backgroundColor() => const Color(0xFF1A1A2E);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    player = Player()..position = size / 2;
    add(player);
  }

  @override
  void onTapDown(TapDownEvent event) {
    player.moveTo(event.canvasPosition);
  }
}
