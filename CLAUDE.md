# Architect — System Design Puzzle Game

## Project Structure

```
lib/
  main.dart              # App entry, Flutter overlays (HUD, palette, dialogs)
  models/                # Pure Dart data models
    node_type.dart       # NodeType enum (user, lb, server, cache, db)
    node_data.dart       # NodeData — position, load, health
    edge_data.dart       # EdgeData + Packet — edges with in-flight packets
    request_type.dart    # RequestType enum (read, compute, write)
    system_graph.dart    # SystemGraph — nodes + edges container
    level.dart           # Level definition
    levels.dart          # Level instances
    constants.dart       # Tuning knobs
  game/
    architect_game.dart  # FlameGame subclass — game state, node/edge management
    simulation.dart      # SimulationEngine — spawn, route, overload, scoring
    components/
      system_node.dart   # Flame component — draggable node with health/load viz
      system_edge.dart   # Flame component — bezier edge with packet rendering
```

## Key Patterns

- **Data vs rendering split**: Models in `lib/models/` are pure Dart (no Flame dependency). Flame components in `lib/game/components/` reference model objects.
- **Request/response flow**: Packets travel forward (request) then backward (response) along the same edge path. Delivery only counts when the response reaches the Users node.
- **Flutter overlays on Flame**: HUD, palette, and dialogs are Flutter widgets layered on top of the GameWidget (not Flame components).

## Commands

- `./run.sh` — run on macOS
- `flutter analyze` — lint
- `flutter test` — run tests

## Conventions

- Use `flutter analyze` before committing — must pass with no issues
- Node types and request types are enums with const properties
- Simulation logic lives in `SimulationEngine`, not in Flame components
