/// The four grid directions a light ray can travel.
///
/// Order matters: index 0 north, 1 east, 2 south, 3 west. The loop guard and
/// the tests both use this index, so never reorder the values.
enum Direction {
  north(0, -1),
  east(1, 0),
  south(0, 1),
  west(-1, 0);

  const Direction(this.dx, this.dy);

  final int dx;
  final int dy;

  Direction get opposite => switch (this) {
        Direction.north => Direction.south,
        Direction.east => Direction.west,
        Direction.south => Direction.north,
        Direction.west => Direction.east,
      };

  bool get isHorizontal => this == Direction.east || this == Direction.west;

  static Direction? tryParse(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'north':
      case 'n':
      case 'up':
        return Direction.north;
      case 'east':
      case 'e':
      case 'right':
        return Direction.east;
      case 'south':
      case 's':
      case 'down':
        return Direction.south;
      case 'west':
      case 'w':
      case 'left':
        return Direction.west;
      default:
        return null;
    }
  }
}
