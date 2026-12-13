/// A cell on the puzzle grid. `col` runs right, `row` runs down.
class GridPosition {
  const GridPosition(this.row, this.col);

  final int row;
  final int col;

  int get x => col;
  int get y => row;

  GridPosition step(int dRow, int dCol) =>
      GridPosition(row + dRow, col + dCol);

  GridPosition neighbour(int dx, int dy) =>
      GridPosition(row + dy, col + dx);

  @override
  bool operator ==(Object other) =>
      other is GridPosition && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'GridPosition($row,$col)';
}
