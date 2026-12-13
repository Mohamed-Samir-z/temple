import 'mirror_state.dart';
import 'puzzle_rules.dart';

/// What sits on one grid cell.
enum CellType {
  floor,
  wall,
  mirror,
  block,
  target,
  door,

  /// A stone the player can slide along its groove, but only while lit.
  movableBlock;

  bool get stopsLight =>
      this == CellType.wall ||
      this == CellType.block ||
      this == CellType.door ||
      this == CellType.movableBlock;

  bool get isTarget => this == CellType.target;

  static CellType? fromChar(String ch) {
    switch (ch) {
      case '.':
        return CellType.floor;
      case '#':
        return CellType.wall;
      case '@':
        return CellType.wall;
      case '/':
      case r'\':
      case '(':
      case ')':
        return CellType.mirror;
      case 'b':
        return CellType.block;
      case 'm':
      case 'v':
        return CellType.movableBlock;
      case 'o':
        return CellType.target;
      case 'D':
        return CellType.door;
      default:
        return null;
    }
  }
}

/// One grid cell: its type, and for mirrors the state and whether it turns.
class Cell {
  const Cell(
    this.type, {
    this.mirror = MirrorState.slash,
    this.rotatable = false,
    this.tint = Tint.plain,
    this.rail = 0,
  });

  const Cell.floor() : this(CellType.floor);

  final CellType type;
  final MirrorState mirror;
  final bool rotatable;

  /// Mirror colour. [Tint.plain] works under every law.
  final int tint;

  /// For a movable stone: which way its groove runs.
  /// 0 none, 1 east-west, 2 north-south.
  final int rail;

  Cell withMirror(MirrorState state) =>
      Cell(type, mirror: state, rotatable: rotatable, tint: tint, rail: rail);
}
