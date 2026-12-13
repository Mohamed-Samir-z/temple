import '../models/direction.dart';
import '../models/mirror_state.dart';

/// Pure reflection maths for a mirror with two states. No Flutter, no I/O.
class MirrorReflector {
  const MirrorReflector._();

  /// The direction a ray leaves a mirror in.
  ///
  /// '/' : north -> east, east -> north, south -> west, west -> south
  /// '\' : north -> west, west -> north, south -> east, east -> south
  static Direction reflect(Direction incoming, MirrorState mirror) {
    if (mirror == MirrorState.slash) {
      switch (incoming) {
        case Direction.north:
          return Direction.east;
        case Direction.east:
          return Direction.north;
        case Direction.south:
          return Direction.west;
        case Direction.west:
          return Direction.south;
      }
    }
    switch (incoming) {
      case Direction.north:
        return Direction.west;
      case Direction.west:
        return Direction.north;
      case Direction.south:
        return Direction.east;
      case Direction.east:
        return Direction.south;
    }
  }
}
