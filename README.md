# Architect

A system design puzzle game built with Flutter and Flame. Drag-and-drop infrastructure components onto a canvas, connect them, and simulate traffic to see if your architecture survives under load.

## Gameplay

1. **Place components** — drag nodes from the palette onto the canvas
2. **Connect them** — drag from a node's right port to another node's left port
3. **Simulate** — hit Play and watch colored traffic packets flow through your system
4. **Survive** — keep your success rate above the target while staying under budget

## Components

| Component | Cost | Capacity | Latency | Behavior |
|-----------|------|----------|---------|----------|
| Users | Free | — | — | Traffic source; place one to spawn requests |
| Load Balancer | $50 | 500 req/s | 5ms | Round-robin distributes to children |
| Server | $100 | 100 req/s | 50ms | Processes requests |
| Cache | $75 | 1000 req/s | 2ms | Absorbs 80% of reads |
| Database | $150 | 50 req/s | 100ms | Terminal storage node |

## Request Types

| Type | Color | Cache | Impact |
|------|-------|-------|--------|
| Read | White | 80% hit rate | Standard load |
| Compute | Orange | No cache | 3× server load |
| Write | Purple | No cache | 2.5× DB load |

## Running

```bash
./run.sh
# or
flutter run -d macos
```

## Tech Stack

- **Flutter** — UI framework
- **Flame** — 2D game engine (rendering, game loop, drag callbacks)
- **Dart** — pure data models and simulation engine
