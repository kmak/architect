import 'level.dart';
import 'node_type.dart';

const level1 = Level(
  name: 'Hello, World!',
  description: 'Maximize throughput while keeping your SLA above 99%.\n'
      'Connect the Requests node to your infrastructure.',
  budget: 400,
  spawnRate: 20,
  duration: 60,
  rampUp: 15,
  slaThreshold: 0.99,
  fixedNodes: [
    FixedNode(type: NodeType.user, x: 80, y: 300),
  ],
);

const allLevels = [level1];
