import 'package:architect/game/architect_game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ArchitectGame can be instantiated', () {
    final game = ArchitectGame();
    expect(game, isNotNull);
  });
}
