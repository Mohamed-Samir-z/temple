import '../models/cell_type.dart';
import '../models/direction.dart';
import '../models/grid_position.dart';
import '../models/level_data.dart';
import '../models/light_ray.dart';
import '../models/mirror_state.dart';
import '../models/puzzle_rules.dart';
import 'mirror_reflector.dart';

/// The answer to one firing of the sun.
///
/// Pure data: where the light went, what it hit, and why it stopped. No
/// colours, no animation, no Flutter.
class LightSolution {
  const LightSolution({
    required this.rays,
    required this.path,
    required this.litCells,
    required this.blockedAt,
    required this.targetLit,
    required this.bounces,
    required this.stopReason,
    required this.steps,
  });

  final List<LightRay> rays;

  /// Every cell the beam crossed, in order, corners included once.
  final List<GridPosition> path;

  final Set<GridPosition> litCells;

  /// The cell where the beam died, or null when it left the board.
  final GridPosition? blockedAt;

  final bool targetLit;
  final int bounces;
  final StopReason stopReason;

  /// How many cells the beam crossed before it stopped.
  final int steps;

  bool get reachedDoor => stopReason == StopReason.door;

  static LightSolution empty() => const LightSolution(
        rays: [],
        path: [],
        litCells: {},
        blockedAt: null,
        targetLit: false,
        bounces: 0,
        stopReason: StopReason.exit,
        steps: 0,
      );
}

/// The game's brain: a deterministic grid raymarch over [LevelData].
///
/// Four directions, mirrors with two states, no lighting simulation, no
/// randomness, no I/O, no knowledge of Flutter.
class LightSolver {
  const LightSolver(this.level, {this.maxSteps = 400});

  final LevelData level;
  final int maxSteps;

  /// Packs a (cell, direction) pair into one integer for the loop guard.
  ///
  /// The cell alone is not enough: a ray may legitimately cross its own path
  /// travelling the other way, and only the pair proves a repeat.
  static int rayKey(GridPosition p, Direction d, int colCount) =>
      (p.row * colCount + p.col) * 4 + d.index;

  LightSolution solve(List<MirrorState> mirrors) {
    assert(
      mirrors.length == level.rotatables.length,
      'need one mirror state per turnable mirror',
    );

    final rays = <LightRay>[];
    final path = <GridPosition>[];
    final lit = <GridPosition>{};
    final seen = <int>{};

    var pos = level.beamStart;
    var direction = level.sourceDirection;
    var bounces = 0;
    var reason = StopReason.exit;
    GridPosition? blockedAt;
    var targetLit = false;

    var rayStart = pos;
    var rayDirection = direction;
    final rayCells = <GridPosition>[];

    void closeRay() {
      if (rayCells.isEmpty) return;
      rays.add(LightRay(
        start: rayStart,
        direction: rayDirection,
        cells: List<GridPosition>.unmodifiable(rayCells),
      ));
      rayCells.clear();
    }

    for (var step = 0; step < maxSteps; step++) {
      if (!level.contains(pos)) {
        reason = StopReason.exit;
        break;
      }

      final key = rayKey(pos, direction, level.colCount);
      if (!seen.add(key)) {
        reason = StopReason.loop;
        break;
      }

      final cell = level.cellAt(pos);
      rayCells.add(pos);
      path.add(pos);
      lit.add(pos);

      if (cell.type == CellType.floor) {
        pos = GridPosition(pos.row + direction.dy, pos.col + direction.dx);
        continue;
      }
      if (cell.type.stopsLight) {
        reason = cell.type == CellType.wall
            ? StopReason.wall
            : cell.type == CellType.door
                ? StopReason.door
                : StopReason.block;
        blockedAt = pos;
        break;
      }
      if (cell.type == CellType.target) {
        reason = StopReason.target;
        blockedAt = pos;
        targetLit = true;
        break;
      }

      // A mirror: bounce, and start a new ray.
      if (level.rules.coloredMirrors &&
          cell.tint != Tint.plain &&
          cell.tint != level.rules.beamTint) {
        reason = StopReason.colorBlocked;
        blockedAt = pos;
        break;
      }
      if (bounces + 1 > level.rules.maxBounces) {
        reason = StopReason.mirrorLimit;
        blockedAt = pos;
        break;
      }
      final index = level.rotatableIndex(pos);
      final state = index >= 0 ? mirrors[index] : cell.mirror;
      final next = MirrorReflector.reflect(direction, state);
      bounces++;
      closeRay();
      pos = GridPosition(pos.row + next.dy, pos.col + next.dx);
      direction = next;
      rayStart = pos;
      rayDirection = next;
    }

    closeRay();

    return LightSolution(
      rays: List<LightRay>.unmodifiable(rays),
      path: List<GridPosition>.unmodifiable(path),
      litCells: Set<GridPosition>.unmodifiable(lit),
      blockedAt: blockedAt,
      targetLit: targetLit,
      bounces: bounces,
      stopReason: reason,
      steps: path.length,
    );
  }
}
