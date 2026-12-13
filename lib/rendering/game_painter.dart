import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/models/cell_type.dart';
import '../core/models/grid_position.dart';
import '../core/models/level_data.dart';
import '../core/models/mirror_state.dart';
import '../core/models/puzzle_rules.dart';
import 'game_colors.dart';
import 'grid_painter.dart';
import 'isometric_projection.dart';

/// The pieces that move: mirrors turning, the eye waking, the gate opening.
class GamePainter extends CustomPainter {
  GamePainter({
    required this.level,
    required this.projection,
    required this.mirrors,
    required this.turnFrom,
    required this.turnProgress,
    required this.turningIndex,
    required this.targetGlow,
    required this.gateOpen,
    required this.pulse,
    required this.highlighted,
    required this.litStone,
  });

  final LevelData level;
  final IsometricProjection projection;
  final List<MirrorState> mirrors;

  /// The mirror states before the last tap, so the plate can spin.
  final List<MirrorState> turnFrom;
  final double turnProgress;
  final int turningIndex;

  final double targetGlow;
  final double gateOpen;
  final double pulse;
  final GridPosition? highlighted;

  /// The stone the beam is resting on, so it can glow and invite a tap.
  final GridPosition? litStone;

  @override
  void paint(Canvas canvas, Size size) {
    final cells = IsometricProjection.depthOrdered(level.rowCount, level.colCount);
    for (final cell in cells) {
      final type = level.cellAt(cell).type;
      switch (type) {
        case CellType.mirror:
          _paintMirror(canvas, cell);
        case CellType.target:
          _paintTarget(canvas, cell);
        case CellType.door:
          _paintGate(canvas, cell);
        case CellType.movableBlock:
          _paintMovableStone(canvas, cell);
        case CellType.floor:
        case CellType.wall:
        case CellType.block:
          break;
      }
    }
  }

  void _paintMirror(Canvas canvas, GridPosition cell) {
    final index = level.rotatableIndex(cell);
    final state = index >= 0 ? mirrors[index] : level.cellAt(cell).mirror;
    final spinning = index >= 0 && index == turningIndex;
    final t = spinning ? turnProgress.clamp(0.0, 1.0) : 1.0;
    final from = spinning ? turnFrom[index] : state;

    final centre = projection.centerOf(cell);
    final slashA = Offset.lerp(centre, projection.leftCorner(cell), 0.82)!;
    final slashB = Offset.lerp(centre, projection.rightCorner(cell), 0.82)!;
    final backA = Offset.lerp(centre, projection.topCorner(cell), 0.82)!;
    final backB = Offset.lerp(centre, projection.bottomCorner(cell), 0.82)!;

    Offset a;
    Offset b;
    if (state == MirrorState.slash) {
      a = Offset.lerp(from == MirrorState.slash ? slashA : backA, slashA, t)!;
      b = Offset.lerp(from == MirrorState.slash ? slashB : backB, slashB, t)!;
    } else {
      a = Offset.lerp(from == MirrorState.backslash ? backA : slashA, backA, t)!;
      b = Offset.lerp(from == MirrorState.backslash ? backB : slashB, backB, t)!;
    }

    final height = projection.tileWidth * TempleStyle.mirrorHeight;

    // Colour law: a mirror of another colour is dead stone under this law.
    final tint = level.cellAt(cell).tint;
    final dead = level.rules.coloredMirrors &&
        tint != Tint.plain &&
        tint != level.rules.beamTint;
    final List<Color> faceColors;
    if (dead) {
      faceColors = [
        GameColors.alpha(GameColors.stone, 0.85),
        GameColors.alpha(GameColors.stone, 0.65),
        GameColors.alpha(GameColors.stone, 0.4),
      ];
    } else if (tint == Tint.lapis) {
      faceColors = [
        GameColors.alpha(Color.lerp(GameColors.navy, GameColors.turquoise, 0.55)!, 0.9),
        GameColors.alpha(Color.lerp(GameColors.navy, GameColors.turquoise, 0.35)!, 0.9),
        GameColors.alpha(GameColors.navy, 0.9),
      ];
    } else if (tint == Tint.amber) {
      faceColors = [
        GameColors.alpha(GameColors.light, 0.9),
        GameColors.alpha(GameColors.gold, 0.95),
        GameColors.alpha(GameColors.gold, 0.5),
      ];
    } else {
      faceColors = [
        GameColors.alpha(GameColors.turquoise, 0.55),
        GameColors.alpha(GameColors.gold, 0.85),
        GameColors.alpha(GameColors.gold, 0.45),
      ];
    }

    canvas.drawOval(
      Rect.fromCenter(
        center: centre + Offset(0, projection.halfHeight * 0.12),
        width: projection.tileWidth * 0.56,
        height: projection.tileHeight * 0.40,
      ),
      Paint()..color = GameColors.alpha(GameColors.ink, 0.32),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: centre + Offset(0, projection.halfHeight * 0.06),
        width: projection.tileWidth * 0.40,
        height: projection.tileHeight * 0.28,
      ),
      Paint()..color = GameColors.alpha(GameColors.gold, 0.35),
    );

    final thickness = Offset(-(b.dy - a.dy), (b.dx - a.dx));
    final length = thickness.distance;
    final side = length == 0 ? Offset.zero : thickness / length * 3.0;

    final face = Path()
      ..moveTo(a.dx, a.dy - height)
      ..lineTo(b.dx, b.dy - height)
      ..lineTo(b.dx, b.dy)
      ..lineTo(a.dx, a.dy)
      ..close();
    final edge = Path()
      ..moveTo(b.dx, b.dy - height)
      ..lineTo(b.dx + side.dx, b.dy - height + side.dy * 0.5)
      ..lineTo(b.dx + side.dx, b.dy + side.dy * 0.5)
      ..lineTo(b.dx, b.dy)
      ..close();

    canvas.drawPath(edge, Paint()..color = GameColors.alpha(GameColors.gold, 0.55));
    canvas.drawPath(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: faceColors,
          stops: const [0.0, 0.45, 1.0],
        ).createShader(face.getBounds()),
    );
    canvas.drawPath(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = GameColors.alpha(
          dead ? GameColors.stone : GameColors.gold,
          dead ? 0.5 : 0.95,
        ),
    );
    canvas.drawLine(
      Offset.lerp(Offset(a.dx, a.dy - height), Offset(b.dx, b.dy - height), 0.18)!,
      Offset.lerp(Offset(a.dx, a.dy - height), Offset(b.dx, b.dy - height), 0.52)!,
      Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = GameColors.alpha(
            dead ? GameColors.stone : const Color(0xFFFFF7E2),
            dead ? 0.35 : 0.95,
          ),
    );

    if (index >= 0) {
      final isTarget = highlighted != null && highlighted == cell;
      canvas.drawPath(
        diamondPath(projection, cell, grow: 1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isTarget ? 2.0 : 1.2
          ..color = GameColors.alpha(
            GameColors.turquoise,
            isTarget ? 0.55 + 0.35 * pulse : 0.26,
          ),
      );
    }
  }

  void _paintMovableStone(Canvas canvas, GridPosition cell) {
    final height = projection.tileWidth * TempleStyle.blockHeight;
    final lit = litStone != null && litStone == cell;
    drawBox(
      canvas,
      projection,
      cell,
      height: height,
      top: lit ? GameColors.turquoise : GameColors.stone,
      left: const Color(0xFF5A636F),
      right: const Color(0xFF474F59),
    );
    final centre = projection.centerOf(cell, z: height);
    if (lit) {
      canvas.drawCircle(
        centre,
        projection.tileWidth * 0.22,
        Paint()
          ..shader = RadialGradient(
            colors: [
              GameColors.alpha(GameColors.turquoise, 0.45 + 0.25 * pulse),
              GameColors.alpha(GameColors.turquoise, 0.0),
            ],
          ).createShader(
              Rect.fromCircle(center: centre, radius: projection.tileWidth * 0.22)),
      );
    }
    // The groove the stone rides on.
    final along = level.cellAt(cell).rail == 2;
    final from = along
        ? projection.topCorner(cell, z: 1)
        : projection.leftCorner(cell, z: 1);
    final to = along
        ? projection.bottomCorner(cell, z: 1)
        : projection.rightCorner(cell, z: 1);
    canvas.drawLine(
      from,
      to,
      Paint()
        ..strokeWidth = 1.6
        ..color = GameColors.alpha(
          lit ? GameColors.turquoise : GameColors.stone,
          lit ? 0.7 : 0.35,
        ),
    );
  }

  void _paintTarget(Canvas canvas, GridPosition cell) {
    final centre = projection.centerOf(cell);
    final radius = projection.tileWidth * 0.17;
    final lit = targetGlow.clamp(0.0, 1.0);

    if (lit > 0) {
      canvas.drawCircle(
        centre,
        radius * (2.6 + 0.5 * pulse),
        Paint()
          ..shader = RadialGradient(
            colors: [
              GameColors.alpha(GameColors.light, 0.45 * lit),
              GameColors.alpha(GameColors.light, 0.0),
            ],
          ).createShader(Rect.fromCircle(center: centre, radius: radius * 3.1)),
      );
      for (var i = 0; i < 2; i++) {
        final wave = (pulse + i * 0.5) % 1.0;
        canvas.drawCircle(
          centre,
          radius * (1.1 + wave * 1.9),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = GameColors.alpha(GameColors.light, (1 - wave) * 0.5 * lit),
        );
      }
    }

    // The eye: an almond with a turquoise iris.
    final eye = Path()
      ..moveTo(centre.dx - radius, centre.dy)
      ..quadraticBezierTo(centre.dx, centre.dy - radius * 0.95, centre.dx + radius, centre.dy)
      ..quadraticBezierTo(centre.dx, centre.dy + radius * 0.95, centre.dx - radius, centre.dy)
      ..close();
    canvas.drawPath(
      eye,
      Paint()
        ..color = lit > 0
            ? Color.lerp(GameColors.turquoise, GameColors.light, lit)!
            : GameColors.turquoise,
    );
    canvas.drawCircle(
      centre,
      radius * 0.34,
      Paint()..color = GameColors.alpha(GameColors.navyDeep, 0.9),
    );
    canvas.drawCircle(
      centre + Offset(-radius * 0.1, -radius * 0.1),
      radius * 0.12,
      Paint()..color = GameColors.alpha(const Color(0xFFFFFFFF), 0.75),
    );
    canvas.drawPath(
      eye,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = GameColors.alpha(GameColors.ink, 0.4),
    );
  }

  void _paintGate(Canvas canvas, GridPosition cell) {
    final centre = projection.centerOf(cell);
    final hw = projection.halfWidth * 0.92;
    final hh = projection.halfHeight * 0.92;
    final height = projection.tileWidth * TempleStyle.gateHeight;
    final open = gateOpen.clamp(0.0, 1.0);
    final slide = open * hw * 0.42;

    canvas.drawOval(
      Rect.fromCenter(
        center: centre + Offset(0, hh * 0.25),
        width: projection.tileWidth * 0.8,
        height: projection.tileHeight * 0.5,
      ),
      Paint()..color = GameColors.alpha(GameColors.ink, 0.32),
    );

    if (open > 0.02) {
      final spill = Rect.fromCenter(
        center: centre + Offset(0, -height * 0.42),
        width: hw * 0.55 * open,
        height: height * 0.8,
      );
      canvas.drawRect(
        spill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              GameColors.alpha(GameColors.light, 0.6 * open),
              GameColors.alpha(GameColors.light, 0.0),
            ],
          ).createShader(spill),
      );
    }

    for (final side in [-1.0, 1.0]) {
      final inner = centre.dx + side * (2 + slide);
      final outer = centre.dx + side * (hw + slide);
      final panel = Path()
        ..moveTo(inner, centre.dy - height)
        ..lineTo(outer, centre.dy - height * 0.62)
        ..lineTo(outer, centre.dy + hh * 0.22)
        ..lineTo(inner, centre.dy + hh * 0.42)
        ..close();
      canvas.drawPath(
        panel,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [GameColors.gold, Color(0xFF8E7748)],
          ).createShader(panel.getBounds()),
      );
      canvas.drawPath(
        panel,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = GameColors.alpha(GameColors.ink, 0.45),
      );
    }

    final lintel = Path()
      ..moveTo(centre.dx - hw * 1.06, centre.dy - height * 0.98)
      ..lineTo(centre.dx + hw * 1.06, centre.dy - height * 0.98)
      ..lineTo(centre.dx + hw * 1.06, centre.dy - height * 0.80)
      ..lineTo(centre.dx - hw * 1.06, centre.dy - height * 0.80)
      ..close();
    final cornice = Path()
      ..moveTo(centre.dx - hw * 1.14, centre.dy - height * 1.08)
      ..lineTo(centre.dx + hw * 1.14, centre.dy - height * 1.08)
      ..lineTo(centre.dx + hw * 1.14, centre.dy - height * 0.98)
      ..lineTo(centre.dx - hw * 1.14, centre.dy - height * 0.98)
      ..close();
    canvas.drawPath(cornice, Paint()..color = const Color(0xFFC2A76C));
    canvas.drawPath(lintel, Paint()..color = GameColors.gold);
    canvas.drawRect(
      Rect.fromLTRB(centre.dx - hw * 1.06, centre.dy - height * 0.98,
          centre.dx + hw * 1.06, centre.dy - height * 0.93),
      Paint()..color = GameColors.alpha(const Color(0xFFFFF7E2), 0.8),
    );
  }

  @override
  bool shouldRepaint(covariant GamePainter old) =>
      old.mirrors != mirrors ||
      old.turnProgress != turnProgress ||
      old.turningIndex != turningIndex ||
      old.targetGlow != targetGlow ||
      old.gateOpen != gateOpen ||
      old.pulse != pulse ||
      old.highlighted != highlighted ||
      old.litStone != litStone ||
      old.projection.tileWidth != projection.tileWidth;

  static double spinEase(double t) {
    final x = t.clamp(0.0, 1.0);
    // A touch of overshoot makes the plate feel physical.
    return 1 - math.pow(1 - x, 3).toDouble() + math.sin(x * math.pi) * 0.04;
  }
}
