import 'package:flutter_test/flutter_test.dart';
import 'package:temple/core/logic/light_solver.dart';
import 'package:temple/core/models/cell_type.dart';
import 'package:temple/core/models/direction.dart';
import 'package:temple/core/models/grid_position.dart';
import 'package:temple/core/models/level_data.dart';
import 'package:temple/core/models/light_ray.dart';
import 'package:temple/core/models/mirror_state.dart';
import 'package:temple/core/models/puzzle_rules.dart';

LevelData board(
  List<String> rows, {
  GridPosition source = const GridPosition(0, 0),
  Direction direction = Direction.east,
  int maxBounces = 8,
}) {
  return LevelData.fromRows(
    id: 'test',
    titleAr: 'اختبار',
    titleEn: 'Test',
    rows: rows,
    source: source,
    sourceDirection: direction,
    rules: PuzzleRules(maxBounces: maxBounces),
  );
}

const blank = [
  '........',
  '........',
  '........',
  '........',
  '........',
  '........',
  '........',
  '........',
];

List<String> withCells(Map<(int, int), String> cells) {
  final rows = List<String>.of(blank);
  cells.forEach((key, value) {
    final row = rows[key.$1].split('');
    row[key.$2] = value;
    rows[key.$1] = row.join();
  });
  return rows;
}

void main() {
  group('LightSolver - the five outcomes', () {
    test('exit: a clear row sends the light off the board', () {
      final solution = LightSolver(board(blank)).solve(const []);
      expect(solution.stopReason, StopReason.exit);
      expect(solution.blockedAt, isNull);
      expect(solution.path.first, const GridPosition(0, 1));
      expect(solution.path.last, const GridPosition(0, 7));
      expect(solution.targetLit, isFalse);
      expect(solution.bounces, 0);
      expect(solution.rays, hasLength(1));
    });

    test('wall: light dies on stone', () {
      final level = board(withCells({(0, 4): '#'}));
      final solution = LightSolver(level).solve(const []);
      expect(solution.stopReason, StopReason.wall);
      expect(solution.blockedAt, const GridPosition(0, 4));
      expect(solution.path.last, const GridPosition(0, 4));
      expect(solution.litCells, contains(const GridPosition(0, 3)));
      expect(solution.litCells, isNot(contains(const GridPosition(0, 5))));
    });

    test('block: a block stops the light the same way', () {
      final level = board(withCells({(0, 3): 'b'}));
      final solution = LightSolver(level).solve(const []);
      expect(solution.stopReason, StopReason.block);
      expect(solution.blockedAt, const GridPosition(0, 3));
    });

    test('door: the closed gate blocks the light', () {
      final level = board(withCells({(0, 5): 'D'}));
      final solution = LightSolver(level).solve(const []);
      expect(solution.stopReason, StopReason.door);
      expect(solution.reachedDoor, isTrue);
    });

    test('target: reaching the eye lights it', () {
      final level = board(withCells({(0, 5): 'o'}));
      final solution = LightSolver(level).solve(const []);
      expect(solution.stopReason, StopReason.target);
      expect(solution.targetLit, isTrue);
      expect(solution.path.last, const GridPosition(0, 5));
    });
  });

  group('LightSolver - mirrors', () {
    test('one mirror redirects the beam', () {
      final level = board(
        withCells({(3, 4): '/', (0, 4): 'o'}),
        source: const GridPosition(3, 0),
      );
      final solution = LightSolver(level).solve(const [MirrorState.slash]);
      expect(solution.targetLit, isTrue);
      expect(solution.bounces, 1);
      expect(solution.rays, hasLength(2));
      expect(solution.rays.first.direction, Direction.east);
      expect(solution.rays.last.direction, Direction.north);
      expect(solution.rays.last.cells.last, const GridPosition(0, 4));
    });

    test('the same mirror in the other state misses', () {
      final level = board(
        withCells({(3, 4): '/', (0, 4): 'o'}),
        source: const GridPosition(3, 0),
      );
      final solution = LightSolver(level).solve(const [MirrorState.backslash]);
      expect(solution.targetLit, isFalse);
      expect(solution.stopReason, StopReason.exit);
    });

    test('two mirrors chain a corner', () {
      final level = board(withCells({
        (0, 3): r'\',
        (6, 3): r'\',
        (6, 6): '/',
        (2, 6): 'o',
      }));
      final solution = LightSolver(level).solve(const [
        MirrorState.backslash,
        MirrorState.backslash,
        MirrorState.slash,
      ]);
      expect(solution.targetLit, isTrue);
      expect(solution.bounces, 3);
      expect(solution.rays, hasLength(4));
    });

    test('a fixed mirror ignores the player settings', () {
      final level = board(withCells({(0, 4): ')', (4, 4): 'o'}));
      // ')' is a fixed backslash mirror: east becomes south, straight to the eye.
      final solution = LightSolver(level).solve(const []);
      expect(level.rotatables, isEmpty);
      expect(solution.targetLit, isTrue);
      expect(solution.stopReason, StopReason.target);
    });

    test('the bounce limit kills a beam that turns too often', () {
      final level = board(
        withCells({(0, 4): '/', (4, 4): 'o'}),
        maxBounces: 0,
      );
      final solution = LightSolver(level).solve(const [MirrorState.slash]);
      expect(solution.stopReason, StopReason.mirrorLimit);
      expect(solution.bounces, 0);
      expect(solution.targetLit, isFalse);
    });
  });

  group('LightSolver - loops and caps', () {
    test('a ray may cross its own path travelling the other way', () {
      // Down, across, then back up through the row it started in.
      final level = board(withCells({
        (0, 4): ')', // east -> south
        (4, 4): '(', // south -> west
        (4, 1): ')', // west -> north, back up through row 0
      }));
      final solution = LightSolver(level).solve(const []);
      final crossings =
          solution.path.where((p) => p == const GridPosition(0, 1)).length;
      expect(crossings, 2, reason: 'the same cell is legal in two directions');
      expect(solution.stopReason, StopReason.exit);
    });

    test('a beam trapped in a ring of mirrors is caught by the loop guard', () {
      // Four fixed mirrors circulate the light with nowhere to escape.
      // Clockwise ring: south -> east -> north -> west -> south ...
      final level = board(
        withCells({
          (3, 1): ')',
          (3, 5): '(',
          (0, 5): ')',
          (0, 1): '(',
        }),
        source: const GridPosition(2, 1),
        direction: Direction.south,
        maxBounces: 100,
      );
      final solution = LightSolver(level).solve(const []);
      expect(solution.stopReason, StopReason.loop);
      expect(solution.steps, lessThan(20));
    });

    test('rayKey packs cell and direction together', () {
      final a = LightSolver.rayKey(const GridPosition(2, 3), Direction.east, 8);
      final b = LightSolver.rayKey(const GridPosition(2, 3), Direction.west, 8);
      final c = LightSolver.rayKey(const GridPosition(3, 2), Direction.east, 8);
      expect(a, isNot(b));
      expect(a, isNot(c));
      expect(a, LightSolver.rayKey(const GridPosition(2, 3), Direction.east, 8));
    });

    test('the step cap protects against runaway beams', () {
      final level = board(blank);
      final solution = LightSolver(level, maxSteps: 3).solve(const []);
      expect(solution.steps, lessThanOrEqualTo(3));
    });
  });

  group('LightSolver - data', () {
    test('lit cells are exactly the crossed cells', () {
      final level = board(withCells({(0, 4): '#'}));
      final solution = LightSolver(level).solve(const []);
      expect(solution.litCells.length, solution.path.length);
      expect(solution.path.toSet(), solution.litCells);
    });

    test('the emitter sits on a wall cell and the beam starts next to it', () {
      final level = board(withCells({(0, 0): '@'}));
      expect(level.cellAt(level.source).type, CellType.wall);
      expect(level.beamStart, const GridPosition(0, 1));
    });

    test('solving is deterministic', () {
      final level = board(withCells({(0, 3): '/', (3, 3): 'o'}));
      final first = LightSolver(level).solve(const [MirrorState.slash]);
      final second = LightSolver(level).solve(const [MirrorState.slash]);
      expect(first.path, second.path);
      expect(first.stopReason, second.stopReason);
    });
  });
}
