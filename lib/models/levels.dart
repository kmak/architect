import 'level.dart';
import 'node_type.dart';

const level1 = Level(
  name: 'Hello, World!',
  description: 'Maximize throughput. You lose after 10 dropped requests.\n'
      'Traffic starts slow and ramps up — build before it overwhelms you.',
  budget: 400,
  startRate: 0.3, // one request every ~3 seconds
  endRate: 40,
  duration: 90,
  fixedNodes: [
    FixedNode(type: NodeType.user, x: 80, y: 300),
  ],
);

const allLevels = [level1];
