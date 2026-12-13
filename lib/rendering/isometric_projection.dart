import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

import '../core/models/grid_position.dart';

/// Fixed isometric camera. No zoom, no pan, no rotation.
///
///   x = x0 + (col - row) * W / 2
///   y = y0 + (col + row) * H / 2   (minus z for height)
class IsometricProjection {
  const IsometricProjection({
    required this.tileWidth,
    required this.tileHeight,
    required this.origin,
  });

  final double tileWidth;
  final double tileHeight;

  /// Screen position of the centre of cell (0, 0).
  final Offset origin;

  /// Fits an 8x8 board into [size], leaving room for the HUD.
  factory IsometricProjection.fit({
    required Size size,
    required int rows,
    required int cols,
    double horizontalPadding = 2,
    double verticalBias = 0.47,
  }) {
    final usableWidth = size.width - horizontalPadding * 2;
    final tileWidth = usableWidth / ((rows + cols) / 2);
    final tileHeight = tileWidth / 2;

    // The diamond board is widest at its middle row.
    final boardHeight = (rows + cols) * tileHeight / 2;
    final centerY = size.height * verticalBias;
    final origin = Offset(
      size.width / 2 - (cols - 1 - (rows - 1)) * tileWidth / 2,
      centerY - boardHeight / 2 + tileHeight / 2,
    );
    return IsometricProjection(
      tileWidth: tileWidth,
      tileHeight: tileHeight,
      origin: origin,
    );
  }

  Offset centerOf(GridPosition p, {double z = 0}) => Offset(
        origin.dx + (p.col - p.row) * tileWidth / 2,
        origin.dy + (p.col + p.row) * tileHeight / 2 - z,
      );

  Offset topCorner(GridPosition p, {double z = 0}) =>
      centerOf(p, z: z) + Offset(0, -tileHeight / 2);

  Offset rightCorner(GridPosition p, {double z = 0}) =>
      centerOf(p, z: z) + Offset(tileWidth / 2, 0);

  Offset bottomCorner(GridPosition p, {double z = 0}) =>
      centerOf(p, z: z) + Offset(0, tileHeight / 2);

  Offset leftCorner(GridPosition p, {double z = 0}) =>
      centerOf(p, z: z) + Offset(-tileWidth / 2, 0);

  /// Inverse projection for taps. Returns the cell only when the point falls
  /// inside that cell's diamond, not merely near its centre.
  GridPosition? hitTest(Offset local) {
    final a = (local.dx - origin.dx) / (tileWidth / 2); // col - row
    final b = (local.dy - origin.dy) / (tileHeight / 2); // col + row
    final col = ((a + b) / 2).round();
    final row = ((b - a) / 2).round();
    final cell = GridPosition(row, col);

    final centre = centerOf(cell);
    final dx = (local.dx - centre.dx).abs() / (tileWidth / 2);
    final dy = (local.dy - centre.dy).abs() / (tileHeight / 2);
    if (dx + dy > 1.0) return null;
    return cell;
  }

  /// Cells in painter's order: far to near.
  static List<GridPosition> depthOrdered(int rows, int cols) {
    final cells = <GridPosition>[
      for (var row = 0; row < rows; row++)
        for (var col = 0; col < cols; col++) GridPosition(row, col),
    ];
    cells.sort((a, b) {
      final byDepth = (a.row + a.col).compareTo(b.row + b.col);
      if (byDepth != 0) return byDepth;
      return a.row.compareTo(b.row);
    });
    return cells;
  }

  /// The full board footprint, used for the drop shadow and the slab.
  List<Offset> boardOutline(int rows, int cols) {
    const top = GridPosition(0, 0);
    final right = GridPosition(0, cols - 1);
    final bottom = GridPosition(rows - 1, cols - 1);
    final left = GridPosition(rows - 1, 0);
    return [
      topCorner(top),
      rightCorner(right),
      bottomCorner(bottom),
      leftCorner(left),
    ];
  }

  double get boardWidth => tileWidth * 1.0;
  double get halfHeight => tileHeight / 2;
  double get halfWidth => tileWidth / 2;

  /// A point [fraction] of the way along a straight run, for beam travel.
  Offset alongRay(Offset from, Offset to, double fraction) {
    final t = fraction.clamp(0.0, 1.0);
    return Offset(from.dx + (to.dx - from.dx) * t, from.dy + (to.dy - from.dy) * t);
  }

  double get diagonal => math.sqrt(halfWidth * halfWidth + halfHeight * halfHeight);
}
