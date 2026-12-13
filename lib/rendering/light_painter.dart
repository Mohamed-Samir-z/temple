import 'package:flutter/material.dart';

import '../core/logic/light_solver.dart';
import '../core/models/grid_position.dart';
import 'game_colors.dart';
import 'grid_painter.dart';
import 'isometric_projection.dart';

/// The sun's beam: one polyline, revealed from the emitter outwards, with slow
/// pulses running along it.
class LightPainter extends CustomPainter {
  LightPainter({
    required this.solution,
    required this.levelSource,
    required this.projection,
    required this.reveal,
    required this.pulse,
    required this.impact,
  });

  final LightSolution solution;
  final GridPosition levelSource;
  final IsometricProjection projection;

  /// 0..1 how much of the beam has been drawn.
  final double reveal;

  /// 0..1 looping heartbeat for the pulses.
  final double pulse;

  /// 0..1 strength of the flash where the beam lands.
  final double impact;

  @override
  void paint(Canvas canvas, Size size) {
    if (solution.path.isEmpty || reveal <= 0) return;

    final points = <Offset>[
      projection.centerOf(levelSource, z: projection.tileWidth * 0.72),
      for (final cell in solution.path)
        projection.centerOf(cell, z: projection.tileWidth * TempleStyle.beamHeight),
    ];

    final visible = _visiblePolyline(points, reveal.clamp(0.0, 1.0));
    if (visible.length < 2) return;

    final path = Path()..moveTo(visible.first.dx, visible.first.dy);
    for (var i = 1; i < visible.length; i++) {
      path.lineTo(visible[i].dx, visible[i].dy);
    }

    final core = GameColors.light;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = GameColors.alpha(core, 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = GameColors.alpha(core, 0.28),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = GameColors.alpha(const Color(0xFFFFF2CE), 0.95),
    );

    // Pulses travelling outward.
    final total = _length(points);
    if (total > 0) {
      for (var i = 0; i < 3; i++) {
        final t = ((pulse + i / 3) % 1.0) * reveal;
        final at = _pointAt(points, total * t);
        canvas.drawCircle(
          at,
          3.2,
          Paint()..color = GameColors.alpha(const Color(0xFFFFF7DE), 0.9),
        );
        canvas.drawCircle(
          at,
          7,
          Paint()
            ..color = GameColors.alpha(core, 0.25)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }
    }

    // A spark wherever the beam turns.
    for (var i = 1; i < points.length - 1; i++) {
      if (points[i] == points[i - 1]) continue;
      canvas.drawCircle(
        points[i],
        4.5,
        Paint()
          ..shader = RadialGradient(
            colors: [
              GameColors.alpha(const Color(0xFFFFF7DE), 0.8),
              GameColors.alpha(core, 0.0),
            ],
          ).createShader(Rect.fromCircle(center: points[i], radius: 4.5)),
      );
    }

    if (impact > 0) {
      final end = visible.last;
      canvas.drawCircle(
        end,
        10 + 16 * impact,
        Paint()
          ..shader = RadialGradient(
            colors: [
              GameColors.alpha(const Color(0xFFFFF2CE), 0.55 * impact),
              GameColors.alpha(GameColors.light, 0.0),
            ],
          ).createShader(Rect.fromCircle(center: end, radius: 10 + 16 * impact)),
      );
    }
  }

  List<Offset> _visiblePolyline(List<Offset> points, double reveal) {
    final total = _length(points);
    if (total <= 0) return points;
    final target = total * reveal;
    final out = <Offset>[points.first];
    var travelled = 0.0;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final segment = (b - a).distance;
      if (travelled + segment <= target) {
        out.add(b);
        travelled += segment;
      } else {
        final t = segment == 0 ? 0.0 : (target - travelled) / segment;
        out.add(Offset.lerp(a, b, t)!);
        break;
      }
    }
    return out;
  }

  double _length(List<Offset> points) {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += (points[i] - points[i - 1]).distance;
    }
    return total;
  }

  Offset _pointAt(List<Offset> points, double distance) {
    var travelled = 0.0;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final segment = (b - a).distance;
      if (travelled + segment >= distance) {
        final t = segment == 0 ? 0.0 : (distance - travelled) / segment;
        return Offset.lerp(a, b, t)!;
      }
      travelled += segment;
    }
    return points.last;
  }

  @override
  bool shouldRepaint(covariant LightPainter old) =>
      !identical(old.solution, solution) ||
      old.reveal != reveal ||
      old.pulse != pulse ||
      old.impact != impact ||
      old.projection.tileWidth != projection.tileWidth;
}
