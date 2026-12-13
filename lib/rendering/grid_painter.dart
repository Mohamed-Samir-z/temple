import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/models/cell_type.dart';
import '../core/models/grid_position.dart';
import '../core/models/level_data.dart';
import 'game_colors.dart';
import 'isometric_projection.dart';

/// Heights used by every painter, in tile-width units.
class TempleStyle {
  const TempleStyle._();

  static const double wallHeight = 0.62;
  static const double blockHeight = 0.42;
  static const double mirrorHeight = 0.66;
  static const double beamHeight = 0.34;
  static const double gateHeight = 1.32;
  static const double slabThickness = 0.16;
}

/// The board itself: sand floor, pale gold walls, stone blocks, the emitter.
///
/// Nothing here moves, so this layer is painted once per level and wrapped in
/// its own RepaintBoundary.
class GridPainter extends CustomPainter {
  GridPainter({
    required this.level,
    required this.projection,
  });

  final LevelData level;
  final IsometricProjection projection;

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackdrop(canvas, size);
    _paintSlab(canvas);
    _paintFloor(canvas);
    _paintSolids(canvas);
    _paintEmitter(canvas);
  }

  void _paintBackdrop(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..shader = GameColors.background.createShader(rect),
    );

    // Warm haze behind the temple, so the board sits in light.
    final centre = projection.centerOf(
      GridPosition(level.rowCount ~/ 2, level.colCount ~/ 2),
    );
    canvas.drawCircle(
      centre,
      projection.tileWidth * 3.4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            GameColors.alpha(GameColors.light, 0.10),
            GameColors.alpha(GameColors.light, 0.0),
          ],
        ).createShader(
            Rect.fromCircle(center: centre, radius: projection.tileWidth * 3.4)),
    );

    // A soft pool of light under the temple floor.
    canvas.drawOval(
      Rect.fromCenter(
        center: centre + Offset(0, projection.tileWidth * 1.35),
        width: projection.tileWidth * 7.2,
        height: projection.tileWidth * 2.6,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: [
            GameColors.alpha(GameColors.gold, 0.10),
            GameColors.alpha(GameColors.gold, 0.0),
          ],
        ).createShader(Rect.fromCenter(
          center: centre + Offset(0, projection.tileWidth * 1.35),
          width: projection.tileWidth * 7.2,
          height: projection.tileWidth * 2.6,
        )),
    );

    // A far horizon line and a few dust motes: depth without noise.
    final horizonY = size.height * 0.30;
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY, size.width, 1),
      Paint()..color = GameColors.alpha(GameColors.gold, 0.06),
    );
    final mote = Paint()..color = GameColors.alpha(GameColors.gold, 0.14);
    for (var i = 0; i < 18; i++) {
      final dx = (i * 137.5) % size.width;
      final dy = horizonY - 40 - ((i * 71.3) % (size.height * 0.24));
      canvas.drawCircle(Offset(dx, dy), i.isEven ? 1.1 : 0.7, mote);
    }
  }

  void _paintSlab(Canvas canvas) {
    final outline = projection.boardOutline(level.rowCount, level.colCount);
    final slab = Path()..addPolygon(outline, true);

    // Drop shadow under the whole board.
    canvas.save();
    canvas.translate(0, projection.tileWidth * 0.22);
    canvas.drawPath(
      slab,
      Paint()
        ..color = GameColors.alpha(GameColors.ink, 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.restore();

    final thickness = projection.tileWidth * TempleStyle.slabThickness;
    final bottom = Path();
    for (var i = 0; i < outline.length; i++) {
      final a = outline[i];
      final b = outline[(i + 1) % outline.length];
      bottom
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(b.dx, b.dy + thickness)
        ..lineTo(a.dx, a.dy + thickness)
        ..close();
    }
    canvas.drawPath(bottom, Paint()..color = GameColors.sandDark);
    canvas.drawPath(
      slab,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [GameColors.sand, GameColors.sandDark],
        ).createShader(slab.getBounds()),
    );
    canvas.drawPath(
      slab,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = GameColors.alpha(GameColors.gold, 0.35),
    );
  }

  void _paintFloor(Canvas canvas) {
    final cells = IsometricProjection.depthOrdered(level.rowCount, level.colCount);
    for (final cell in cells) {
      final type = level.cellAt(cell).type;
      if (type == CellType.wall) continue;
      final path = diamondPath(projection, cell, grow: -1.1);
      final shade = ((cell.row * 7 + cell.col * 3) % 5) / 100;
      canvas.drawPath(
        path,
        Paint()..color = GameColors.sand.withValues(alpha: 0.92 - shade),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = GameColors.alpha(GameColors.sandEdge, 0.55),
      );
      // Carved glyph on a scattering of tiles: texture, not noise.
      if ((cell.row * 5 + cell.col * 11) % 7 == 0) {
        _paintGlyph(canvas, cell);
      }
    }
  }

  void _paintGlyph(Canvas canvas, GridPosition cell) {
    final centre = projection.centerOf(cell);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round
      ..color = GameColors.alpha(GameColors.sandEdge, 0.5);
    final s = projection.tileWidth * 0.09;
    canvas.drawLine(centre + Offset(-s, -s * 0.5), centre + Offset(s, -s * 0.5), paint);
    canvas.drawLine(centre + Offset(0, -s * 0.5), centre + Offset(0, s * 0.9), paint);
    canvas.drawCircle(centre + Offset(0, -s * 1.1), s * 0.42, paint);
  }

  void _paintSolids(Canvas canvas) {
    final cells = IsometricProjection.depthOrdered(level.rowCount, level.colCount);
    for (final cell in cells) {
      final type = level.cellAt(cell).type;
      if (type == CellType.wall) {
        drawBox(
          canvas,
          projection,
          cell,
          height: projection.tileWidth * TempleStyle.wallHeight,
          top: GameColors.gold,
          left: const Color(0xFFC2A76C),
          right: const Color(0xFF9A824F),
        );
      } else if (type == CellType.block) {
        drawBox(
          canvas,
          projection,
          cell,
          height: projection.tileWidth * TempleStyle.blockHeight,
          top: GameColors.stone,
          left: const Color(0xFF5A636F),
          right: const Color(0xFF474F59),
        );
        // A crack so the stone reads as dead, not decorative.
        final centre = projection.centerOf(
          cell,
          z: projection.tileWidth * TempleStyle.blockHeight,
        );
        final crack = Paint()
          ..color = GameColors.alpha(GameColors.ink, 0.45)
          ..strokeWidth = 1.1
          ..style = PaintingStyle.stroke;
        canvas.drawPath(
          Path()
            ..moveTo(centre.dx - 7, centre.dy - 2)
            ..lineTo(centre.dx - 1, centre.dy + 3)
            ..lineTo(centre.dx + 5, centre.dy - 1),
          crack,
        );
      }
    }
  }

  void _paintEmitter(Canvas canvas) {
    final source = level.source;
    final centre = projection.centerOf(source);
    final h = projection.tileWidth * 1.35;

    // Obelisk shaft behind the sun disc.
    final shaft = Path()
      ..moveTo(centre.dx - 9, centre.dy + 3)
      ..lineTo(centre.dx - 4, centre.dy - h)
      ..lineTo(centre.dx + 4, centre.dy - h)
      ..lineTo(centre.dx + 9, centre.dy + 3)
      ..close();
    canvas.drawPath(
      shaft,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [GameColors.gold, Color(0xFF8E7748)],
        ).createShader(shaft.getBounds()),
    );

    final discCentre = Offset(centre.dx, centre.dy - h - 2);
    final radius = projection.tileWidth * 0.16;
    canvas.drawCircle(
      discCentre,
      radius * 2.4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            GameColors.alpha(GameColors.light, 0.45),
            GameColors.alpha(GameColors.light, 0.0),
          ],
        ).createShader(Rect.fromCircle(center: discCentre, radius: radius * 2.4)),
    );
    canvas.drawCircle(
      discCentre,
      radius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFE7A8), GameColors.light],
        ).createShader(Rect.fromCircle(center: discCentre, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant GridPainter old) =>
      !identical(old.level, level) ||
      old.projection.tileWidth != projection.tileWidth ||
      old.projection.origin != projection.origin;
}

/// Draws an extruded iso box standing on [cell].
void drawBox(
  Canvas canvas,
  IsometricProjection projection,
  GridPosition cell, {
  required double height,
  required Color top,
  required Color left,
  required Color right,
  double base = 0,
}) {
  final hw = projection.halfWidth;
  final hh = projection.halfHeight;
  final baseCentre = projection.centerOf(cell, z: base);
  final topCentre = projection.centerOf(cell, z: base + height);

  final topFace = Path()
    ..moveTo(topCentre.dx, topCentre.dy - hh)
    ..lineTo(topCentre.dx + hw, topCentre.dy)
    ..lineTo(topCentre.dx, topCentre.dy + hh)
    ..lineTo(topCentre.dx - hw, topCentre.dy)
    ..close();
  final leftFace = Path()
    ..moveTo(topCentre.dx - hw, topCentre.dy)
    ..lineTo(topCentre.dx, topCentre.dy + hh)
    ..lineTo(baseCentre.dx, baseCentre.dy + hh)
    ..lineTo(baseCentre.dx - hw, baseCentre.dy)
    ..close();
  final rightFace = Path()
    ..moveTo(topCentre.dx + hw, topCentre.dy)
    ..lineTo(topCentre.dx, topCentre.dy + hh)
    ..lineTo(baseCentre.dx, baseCentre.dy + hh)
    ..lineTo(baseCentre.dx + hw, baseCentre.dy)
    ..close();

  canvas.drawPath(leftFace, Paint()..color = left);
  canvas.drawPath(rightFace, Paint()..color = right);
  canvas.drawPath(topFace, Paint()..color = top);
  canvas.drawPath(
    topFace,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = GameColors.alpha(GameColors.ink, 0.18),
  );
}

/// Convenience for painters that need the tile diamond.
Path diamondPath(IsometricProjection projection, GridPosition cell,
    {double z = 0, double grow = 0}) {
  final centre = projection.centerOf(cell, z: z);
  final hw = projection.halfWidth + grow;
  final hh = projection.halfHeight + grow;
  return Path()
    ..moveTo(centre.dx, centre.dy - hh)
    ..lineTo(centre.dx + hw, centre.dy)
    ..lineTo(centre.dx, centre.dy + hh)
    ..lineTo(centre.dx - hw, centre.dy)
    ..close();
}

/// Small helper so callers do not import dart:math just for a clamp.
double easeOutCubic(double t) {
  final x = t.clamp(0.0, 1.0);
  return 1 - math.pow(1 - x, 3).toDouble();
}
