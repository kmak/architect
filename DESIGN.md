# Architect — System Design Puzzle Game

## Concept
Players drag-and-drop infrastructure components (load balancers, servers, caches, databases) onto a canvas, connect them with draggable edges, and simulate traffic flowing through as visible packets. Goal: build a system that survives increasing load within a budget.

## Node Types

| ID | Label | Cost | Capacity (req/s) | Latency (ms) | Notes |
|----|-------|------|-------------------|---------------|-------|
| `lb` | Load Balancer | $50 | 500 | 5 | Distributes to children equally |
| `server` | Server | $100 | 100 | 50 | Processes requests |
| `cache` | Cache | $75 | 1000 | 2 | Absorbs 80% of reads |
| `db` | Database | $150 | 50 | 100 | Terminal storage node |

## Data Models (pure Dart)

### NodeType (enum)
`lb`, `server`, `cache`, `db` — each carries label, color, cost, capacity, latency.

### NodeData
- `id` (String, uuid)
- `type` (NodeType)
- `position` (Vector2) — canvas coords
- `currentLoad` (double) — live requests/s hitting this node
- `health` (0.0–1.0) — drops when overloaded

### EdgeData
- `id` (String)
- `fromId` / `toId` (String) — node ids
- `packets` (List<double>) — progress 0→1 for each in-flight packet

### SystemGraph
- `nodes` (Map<String, NodeData>)
- `edges` (List<EdgeData>)
- helpers: `addNode`, `removeNode`, `addEdge`, `removeEdge`, `childrenOf(id)`, `parentsOf(id)`

### Level
- `name`, `description`
- `budget` (int)
- `spawnRate` (double) — requests/s
- `duration` (double) — seconds
- `rampUp` (double) — seconds to reach full spawnRate
- `winCondition` — % requests that must succeed

### Constants
Shared tuning knobs: overload threshold, health decay rate, packet speed, palette entries.

## Rendering

### SystemNode (Flame Component)
- Rounded-rect with icon + label
- Draggable (DragCallbacks)
- Color-coded by type; border tint shifts green→yellow→red based on `health`
- Shows small load bar underneath

### SystemEdge (Flame Component)
- Quadratic bezier from source center to target center
- Drawn as a semi-transparent line
- Drag-to-connect: start drag from node output port → release on another node

### Packet (Flame Component)
- Small colored circle (4px radius)
- Moves along parent edge's bezier path at constant speed
- Removed when progress ≥ 1

## Component Palette
- Row of draggable node "stamps" at bottom of screen
- Drag off palette → creates a new SystemNode on canvas
- Shows cost; grayed out if over budget

## Simulation Engine
Each tick (`update(dt)`):
1. **Spawn** — create request packets at entry point at `spawnRate`
2. **Route** — at each node, pick a child edge (round-robin for LB, random otherwise)
3. **Process** — node absorbs packet for `latency` ms; if cache, 80% chance to respond immediately
4. **Overload** — if `currentLoad > capacity`, health decays; below 0.25 → node drops packets
5. **Score** — delivered packets / total spawned; compare to `winCondition`

## HUD (Flutter Overlays)
- **Top bar**: level name, timer, budget remaining, request success rate
- **Build / Simulate toggle**: switch between editing and running
- **Speed controls**: 1× / 2× / 4×
- **Win/Lose dialog**: shown when timer expires

## Level 1 — "Hello, World!"
- Budget: $400
- Spawn: 80 req/s, ramp over 10s, duration 30s
- Win: ≥ 90% delivered
- Minimal solution: 1 LB → 1 Server → 1 DB ($300)

## Implementation Order
1. Data models (pure Dart) — `node_type.dart`, `node_data.dart`, `edge_data.dart`, `system_graph.dart`, `level.dart`, `constants.dart`
2. Node rendering & drag-and-drop — `system_node.dart`
3. Edge rendering & drag-to-connect — `system_edge.dart`
4. Component palette — drag from palette to canvas
5. Packet visuals — small dots flowing along edges
6. Simulation engine — spawn, route, overload, win/lose
7. HUD & level UI — Flutter overlays
8. First level — "Hello, World!"
