import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game/architect_game.dart';
import 'models/constants.dart';
import 'models/node_type.dart';

void main() {
  final game = ArchitectGame();
  runApp(ArchitectApp(game: game));
}

class ArchitectApp extends StatelessWidget {
  const ArchitectApp({super.key, required this.game});
  final ArchitectGame game;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        body: Stack(
          children: [
            // Game canvas
            GameWidget(game: game),
            // HUD overlay
            _HudOverlay(game: game),
            // Palette at bottom
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _Palette(game: game),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// HUD Overlay
// ============================================================

class _HudOverlay extends StatefulWidget {
  const _HudOverlay({required this.game});
  final ArchitectGame game;

  @override
  State<_HudOverlay> createState() => _HudOverlayState();
}

class _HudOverlayState extends State<_HudOverlay> {
  @override
  void initState() {
    super.initState();
    widget.game.onStateChanged = () {
      if (mounted) setState(() {});
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.game.simState;
    final level = widget.game.currentLevel;

    return SafeArea(
      child: Stack(
        children: [
          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xDDFFFFFF), Color(0x00FFFFFF)],
                ),
              ),
              child: Row(
                children: [
                  // Level name
                  Flexible(
                    child: Text(
                      level.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  // Timer
                  _StatChip(
                    icon: Icons.timer,
                    label:
                        '${state.elapsed.toStringAsFixed(0)}s / ${level.duration.toInt()}s',
                  ),
                  const SizedBox(width: 16),
                  // Current rate
                  _StatChip(
                    icon: Icons.speed,
                    label:
                        '${level.spawnRateAt(state.elapsed).toStringAsFixed(1)} req/s',
                    color: Colors.black38,
                  ),
                  const SizedBox(width: 16),
                  // Budget
                  _StatChip(
                    icon: Icons.attach_money,
                    label: '\$${widget.game.budgetRemaining}',
                    color: widget.game.budgetRemaining < 0
                        ? Colors.red
                        : Colors.green,
                  ),
                  const SizedBox(width: 16),
                  // SLA
                  _StatChip(
                    icon: Icons.shield_outlined,
                    label:
                        'SLA ${(state.successRate * 100).toStringAsFixed(1)}%',
                    color: state.successRate >= level.slaThreshold
                        ? Colors.green
                        : Colors.red,
                  ),
                  const SizedBox(width: 16),
                  // Score
                  _StatChip(
                    icon: Icons.star_outline,
                    label: '${state.score}',
                    color: Colors.amber,
                  ),
                  const Spacer(),
                  // Speed controls
                  if (state.running || state.paused) ...[
                    for (final entry in {1.0: '>', 2.0: '>>', 3.0: '>>>'}.entries)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: _SpeedButton(
                          label: entry.value,
                          active: state.speed == entry.key,
                          onTap: () => widget.game.setSpeed(entry.key),
                        ),
                      ),
                    const SizedBox(width: 12),
                  ],
                  // Play / Pause / Resume
                  if (state.running)
                    _ActionButton(
                      icon: Icons.pause,
                      label: 'Pause',
                      onTap: widget.game.pauseSimulation,
                    )
                  else
                    _ActionButton(
                      icon: Icons.play_arrow,
                      label: state.paused ? 'Resume' : 'Simulate',
                      onTap: widget.game.toggleSimulation,
                    ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.refresh,
                    label: 'Reset',
                    onTap: widget.game.resetSimulation,
                  ),
                ],
              ),
            ),
          ),
          // Win / Lose dialog
          if (state.finished)
            Center(
              child: _ResultDialog(
                slaBreached: state.slaBreached,
                score: state.score,
                successRate: state.successRate,
                slaThreshold: level.slaThreshold,
                onReset: widget.game.resetSimulation,
              ),
            ),
          // Level description (shown when not simulating and no nodes placed)
          if (!state.running &&
              !state.finished &&
              widget.game.graph.nodes.length <=
                  level.fixedNodes.length)
            Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.all(48),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.black12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'ARCHITECT',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        letterSpacing: 8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      level.description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Drag components from the palette below.\n'
                      'Drag from a node\'s right port to another node\'s left port to connect.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Colors.black38),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// Palette
// ============================================================

class _Palette extends StatelessWidget {
  const _Palette({required this.game});
  final ArchitectGame game;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: GameConstants.paletteHeight,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0xDDFFFFFF), Color(0x00FFFFFF)],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: NodeType.values
            .where((type) => type != NodeType.user)
            .map((type) => _PaletteItem(type: type, game: game))
            .toList(),
      ),
    );
  }
}

class _PaletteItem extends StatelessWidget {
  const _PaletteItem({required this.type, required this.game});
  final NodeType type;
  final ArchitectGame game;

  @override
  Widget build(BuildContext context) {
    final canAfford = type.cost <= game.budgetRemaining;
    final isSimulating = game.isSimulating;

    return Opacity(
      opacity: (canAfford && !isSimulating) ? 1.0 : 0.4,
      child: Draggable<NodeType>(
        data: canAfford && !isSimulating ? type : null,
        feedback: Material(
          color: Colors.transparent,
          child: _NodeCard(type: type),
        ),
        childWhenDragging: Opacity(
          opacity: 0.3,
          child: _NodeCard(type: type),
        ),
        onDragEnd: (details) {
          if (!canAfford || isSimulating) return;
          // Convert screen position to game canvas position
          final renderBox = context.findRenderObject() as RenderBox?;
          if (renderBox == null) return;

          // Use global position offset by palette item size
          final pos = Vector2(
            details.offset.dx + GameConstants.nodeWidth / 2,
            details.offset.dy + GameConstants.nodeHeight / 2,
          );
          game.addNodeAtPosition(type, pos);
        },
        child: _NodeCard(type: type),
      ),
    );
  }
}

class _NodeCard extends StatelessWidget {
  const _NodeCard({required this.type});
  final NodeType type;

  @override
  Widget build(BuildContext context) {
    final isFinite = type.capacity != double.infinity;
    final statsLine = [
      if (isFinite) '${type.capacity.toInt()} req/s',
      if (type.latencyMs > 0) '${type.latencyMs}ms',
    ].join(' · ');

    return Container(
      width: 120,
      height: 80,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: type.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: type.color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        children: [
          // Symbol
          SizedBox(
            width: 40,
            child: Center(
              child: Text(
                type.symbol,
                style: TextStyle(fontSize: 22, color: type.color),
              ),
            ),
          ),
          // Details
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type.label,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (statsLine.isNotEmpty)
                    Text(
                      statsLine,
                      style: const TextStyle(color: Colors.black38, fontSize: 9),
                    ),
                  Text(
                    type.cost > 0 ? '\$${type.cost}' : 'FREE',
                    style: TextStyle(
                      color: type.color,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Shared widgets
// ============================================================

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    this.color = Colors.black54,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(color: color, fontSize: 13)),
      ],
    );
  }
}

class _SpeedButton extends StatelessWidget {
  const _SpeedButton({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? Colors.black12 : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.black26),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.black87 : Colors.black38,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black12,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: Colors.black87),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultDialog extends StatelessWidget {
  const _ResultDialog({
    required this.slaBreached,
    required this.score,
    required this.successRate,
    required this.slaThreshold,
    required this.onReset,
  });
  final bool slaBreached;
  final int score;
  final double successRate;
  final double slaThreshold;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: const Color(0xEE1A1A2E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: slaBreached ? Colors.red : Colors.amber,
          width: 2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            slaBreached ? Icons.warning_amber_rounded : Icons.emoji_events,
            size: 64,
            color: slaBreached ? Colors.red : Colors.amber,
          ),
          const SizedBox(height: 16),
          Text(
            slaBreached ? 'SLA BREACH' : 'SIMULATION COMPLETE',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: slaBreached ? Colors.red : Colors.amber,
            ),
          ),
          const SizedBox(height: 12),
          if (!slaBreached)
            Text(
              'Score: $score requests delivered',
              style: const TextStyle(
                color: Colors.amber,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'SLA: ${(successRate * 100).toStringAsFixed(1)}% '
            '(threshold: ${(slaThreshold * 100).toStringAsFixed(0)}%)',
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
