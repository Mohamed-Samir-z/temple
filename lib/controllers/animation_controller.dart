import 'package:flutter/animation.dart';

/// All the timings in one place, driven by one ticker.
///
/// mirror turn 180ms, beam travel 350ms, target light 250ms, success 500ms.
class GameAnimations {
  GameAnimations(TickerProvider vsync)
      : turn = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 180),
          value: 1,
        ),
        beam = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 350),
          value: 1,
        ),
        target = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 250),
        ),
        success = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 500),
        ),
        pulse = AnimationController(
          vsync: vsync,
          duration: const Duration(milliseconds: 2400),
        );

  final AnimationController turn;
  final AnimationController beam;
  final AnimationController target;
  final AnimationController success;
  final AnimationController pulse;

  void startPulse() {
    if (!pulse.isAnimating) pulse.repeat();
  }

  void playTurn() => turn.forward(from: 0);

  void playBeam() => beam.forward(from: 0);

  void playTarget() => target.forward(from: 0);

  void playSuccess() => success.forward(from: 0);

  void resetToStart() {
    turn.value = 1;
    beam.value = 1;
    target.value = 0;
    success.value = 0;
  }

  void dispose() {
    turn.dispose();
    beam.dispose();
    target.dispose();
    success.dispose();
    pulse.dispose();
  }
}
