import 'direction.dart';
import 'grid_position.dart';

/// One straight run of light between two events (a mirror, a wall, the edge).
class LightRay {
  const LightRay({
    required this.start,
    required this.direction,
    required this.cells,
  });

  final GridPosition start;
  final Direction direction;

  /// Every cell the run crosses, in travel order.
  final List<GridPosition> cells;

  GridPosition get end => cells.isEmpty ? start : cells.last;

  int get length => cells.length;

  @override
  String toString() => 'LightRay($start -> $end ${direction.name})';
}

/// Why a ray stopped travelling.
enum StopReason {
  /// It left the board.
  exit,

  /// It hit a wall.
  wall,

  /// It hit a block.
  block,

  /// It hit the closed gate.
  door,

  /// It reached the target eye.
  target,

  /// It ran out of allowed bounces.
  mirrorLimit,

  /// It hit a mirror of another colour under the "one colour" law.
  colorBlocked,

  /// It came back to a cell it had already crossed the same way.
  loop,

  /// It hit the step cap.
  steps,
}
