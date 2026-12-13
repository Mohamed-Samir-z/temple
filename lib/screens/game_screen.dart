import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/strings.dart';
import '../controllers/animation_controller.dart';
import '../controllers/game_controller.dart';
import '../controllers/sound_controller.dart';
import '../core/models/cell_type.dart';
import '../core/models/grid_position.dart';
import '../core/models/light_ray.dart';
import '../rendering/game_painter.dart';
import '../rendering/grid_painter.dart';
import '../rendering/isometric_projection.dart';
import '../rendering/light_painter.dart';
import '../rendering/success_burst_painter.dart';
import '../widgets/hud.dart';
import '../widgets/level_complete_overlay.dart';

/// The whole game on one screen: a fixed isometric camera, one tap to turn a
/// mirror, and a beam that is solved once per tap, never per frame.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.controller,
    required this.strings,
    required this.onToggleLanguage,
  });

  final GameController controller;
  final Strings strings;
  final VoidCallback onToggleLanguage;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late final GameAnimations _animations;
  final SoundController _sound = SoundController();

  GridPosition? _selected;
  int _seenTurns = 0;
  int _seenSolves = 0;
  int _seenLevel = -1;

  @override
  void initState() {
    super.initState();
    _animations = GameAnimations(this)..startPulse();
    _sound.enabled = widget.controller.soundEnabled;
    _seenLevel = widget.controller.levelIndex;
    _animations.playBeam();
    widget.controller.addListener(_onPuzzleChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onPuzzleChanged);
    _animations.dispose();
    _sound.dispose();
    super.dispose();
  }

  void _onPuzzleChanged() {
    final controller = widget.controller;
    _sound.enabled = controller.soundEnabled;

    if (controller.levelIndex != _seenLevel) {
      _seenLevel = controller.levelIndex;
      _selected = null;
      _animations.playBeam();
      _animations.target.value = 0;
      _animations.success.value = 0;
      return;
    }

    if (controller.moves != _seenTurns) {
      _seenTurns = controller.moves;
      _animations.playTurn();
      _animations.playBeam();
      _sound.play(GameSound.turn);
      final reason = controller.solution.stopReason;
      if (reason == StopReason.block || reason == StopReason.wall) {
        _sound.play(GameSound.block);
      } else {
        _sound.play(GameSound.light);
      }
    }

    if (controller.solveCount != _seenSolves) {
      _seenSolves = controller.solveCount;
      _animations.playTarget();
      _animations.playSuccess();
      // The eye opening is the one moment worth a real jolt in the hand.
      HapticFeedback.heavyImpact();
      _sound.play(GameSound.target);
      Future<void>.delayed(const Duration(milliseconds: 220), () {
        if (mounted) _sound.play(GameSound.success);
      });
    }
  }

  void _handleTap(Offset local, IsometricProjection projection) {
    final cell = projection.hitTest(local);
    if (cell == null) return;
    if (widget.controller.level.cellAt(cell).type == CellType.movableBlock) {
      if (widget.controller.litStone == cell) {
        HapticFeedback.mediumImpact();
        _sound.play(GameSound.turn);
        widget.controller.tap(cell);
      } else {
        _sound.play(GameSound.block);
      }
      return;
    }
    final index = widget.controller.level.rotatableIndex(cell);
    if (index < 0) {
      _sound.play(GameSound.block);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _selected = cell);
    widget.controller.tap(cell);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1622),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final controller = widget.controller;
          return LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              final projection = IsometricProjection.fit(
                size: size,
                rows: controller.level.rowCount,
                cols: controller.level.colCount,
              );

              return AnimatedBuilder(
                animation: Listenable.merge([
                  _animations.turn,
                  _animations.beam,
                  _animations.target,
                  _animations.success,
                  _animations.pulse,
                ]),
                builder: (context, _) {
                  final pulse = 1 - (_animations.pulse.value * 2 - 1).abs();
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(
                        child: CustomPaint(
                          painter: GridPainter(
                            level: controller.level,
                            projection: projection,
                          ),
                        ),
                      ),
                      RepaintBoundary(
                        child: CustomPaint(
                          painter: LightPainter(
                            solution: controller.solution,
                            levelSource: controller.level.source,
                            projection: projection,
                            reveal: _animations.beam.value,
                            pulse: pulse,
                            impact:
                                controller.solved ? _animations.target.value : 0,
                          ),
                        ),
                      ),
                      RepaintBoundary(
                        child: CustomPaint(
                          painter: GamePainter(
                            level: controller.level,
                            projection: projection,
                            mirrors: controller.mirrors,
                            turnFrom: controller.mirrorsBeforeTurn,
                            turnProgress:
                                GamePainter.spinEase(_animations.turn.value),
                            turningIndex: controller.lastTurnIndex,
                            targetGlow: _animations.target.value,
                            gateOpen: _animations.success.value,
                            pulse: pulse,
                            highlighted: _selected,
                            litStone: controller.litStone,
                          ),
                        ),
                      ),
                      if (controller.solved &&
                          controller.level.targets.isNotEmpty)
                        RepaintBoundary(
                          child: CustomPaint(
                            painter: SuccessBurstPainter(
                              origin: projection
                                  .centerOf(controller.level.targets.first),
                              progress: _animations.success.value,
                              seed: controller.level.id.hashCode,
                            ),
                          ),
                        ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (details) =>
                            _handleTap(details.localPosition, projection),
                      ),
                      SafeArea(
                        child: Column(
                          children: [
                            GameHud(
                              strings: widget.strings,
                              level: controller.level,
                              levelNumber: controller.levelNumber,
                              moves: controller.moves,
                              stars: controller.starsFor(controller.levelIndex),
                              best: controller.level.par,
                              soundEnabled: controller.soundEnabled,
                              onBack: () => Navigator.of(context).maybePop(),
                              onReset: () {
                                HapticFeedback.lightImpact();
                                setState(() => _selected = null);
                                controller.reset();
                              },
                              onToggleSound: () {
                                controller
                                    .setSoundEnabled(!controller.soundEnabled);
                              },
                              onToggleLanguage: widget.onToggleLanguage,
                            ),
                            const Spacer(),
                            if (controller.solved)
                              FadeTransition(
                                opacity: _animations.success,
                                child: ScaleTransition(
                                  scale: Tween<double>(begin: 0.94, end: 1.0)
                                      .animate(CurvedAnimation(
                                    parent: _animations.success,
                                    curve: Curves.easeOutBack,
                                  )),
                                  child: LevelCompleteOverlay(
                                    strings: widget.strings,
                                    stars: controller.stars,
                                    moves: controller.moves,
                                    best: controller.level.par,
                                    isLastLevel: !controller.hasNext,
                                    onNext: () {
                                      if (!controller.hasNext) {
                                        Navigator.of(context).maybePop();
                                      } else {
                                        controller.nextLevel();
                                      }
                                    },
                                    onReplay: () {
                                      setState(() => _selected = null);
                                      controller.reset();
                                    },
                                  ),
                                ),
                              ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
