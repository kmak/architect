import 'level.dart';
import 'node_type.dart';

const level1 = Level(
  name: 'Hello, World!',
  description: 'Build a simple system that can handle 80 req/s.\n'
      'Connect the Requests node to your infrastructure.',
  budget: 400,
  spawnRate: 80,
  duration: 30,
  rampUp: 10,
  winCondition: 0.9,
  fixedNodes: [
    FixedNode(type: NodeType.user, x: 80, y: 300),
  ],
);

const allLevels = [level1];
