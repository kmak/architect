import 'level.dart';

const level1 = Level(
  name: 'Hello, World!',
  description: 'Build a simple system that can handle 80 req/s.\n'
      'Try: Users → Load Balancer → Server → Database',
  budget: 400,
  spawnRate: 80,
  duration: 30,
  rampUp: 10,
  winCondition: 0.9,
);

const allLevels = [level1];
