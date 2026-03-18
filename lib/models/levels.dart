import 'level.dart';
import 'node_type.dart';

const level1 = Level(
  name: 'Hello, World!',
  description: 'Maximize throughput while keeping your SLA above 99%.\n'
      'Traffic starts slow and ramps up — build before it overwhelms you.',
  budget: 400,
  startRate: 1, // 1 req/s at start
  endRate: 40, // 40 req/s by the end
  duration: 60,
  slaThreshold: 0.99,
  fixedNodes: [
    FixedNode(type: NodeType.user, x: 80, y: 300),
  ],
);

const allLevels = [level1];
