import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game_colors.dart';

/// The moment the eye opens: a burst of light leaving the target cell.
///
/// Deterministic from a seed, so the same level always bursts the same way and
/// nothing is allocated per frame beyond the paint itself.
class SuccessBurstPainter extends CustomPainter {
  const SuccessBurstPainter({
    required this.origin,
    required this.progress,
    required this.seed,
  });

  /// Screen position of the cell that lit up.
  final Offset origin;

  /// 0 to 1, driven by the success animation.
  final double progress;

  final int seed;

  static const int particleCount = 30;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;

    final t = Curves.easeOutCubic.transform(progress);
    final fade = (1 - t).clamp(0.0, 1.0);
    final random = math.Random(seed);
    final paint = Paint()..style = PaintingStyle.fill;

    // The halo first: a ring that widens and dies.
    paint.color = GameColors.alpha(GameColors.light, 0.30 * fade);
    canvas.drawCircle(origin, 12 + 62 * t, paint);

    // A hard white ring, so the burst reads even on sand.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = Colors.white.withValues(alpha: 0.55 * fade);
    canvas.drawCircle(origin, 8 + 70 * t, ring);

    for (var i = 0; i < particleCount; i++) {
      final angle = random.nextDouble() * math.pi * 2;
      final speed = 34 + random.nextDouble() * 92;
      final size = 0.7 + random.nextDouble();
      final rise = 20 + random.nextDouble() * 26;
      final position = origin +
          Offset(
            math.cos(angle) * speed * t,
            math.sin(angle) * speed * t * 0.5 - rise * t,
          );
      paint.color = i.isEven
          ? Colors.white.withValues(alpha: 0.95 * fade)
          : GameColors.alpha(GameColors.light, 0.9 * fade);
      canvas.drawCircle(position, (3.2 - 2.0 * t) * size, paint);
    }
  }

  @override
  bool shouldRepaint(SuccessBurstPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.origin != origin ||
      oldDelegate.seed != seed;
}
