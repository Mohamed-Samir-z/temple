import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:temple/controllers/game_controller.dart';
import 'package:temple/data/level_source.dart';
import 'package:temple/core/logic/light_solver.dart';
import 'package:temple/core/models/cell_type.dart';
import 'package:temple/core/models/direction.dart';
import 'package:temple/core/models/grid_position.dart';
import 'package:temple/core/models/level_data.dart';
import 'package:temple/core/models/light_ray.dart';
import 'package:temple/core/models/puzzle_rules.dart';
import 'package:temple/data/level_repository.dart';
import 'package:temple/data/save_repository.dart';

LevelData _pushBoard({required bool law}) => LevelData.fromRows(
      id: 'push-probe',
      titleAr: 'اختبار',
      titleEn: 'Probe',
      rows: const [
        '........',
        '........',
        '........',
        '@..v..o.',
        '........',
        '........',
        '........',
        '.......D',
      ],
      source: const GridPosition(3, 0),
      sourceDirection: Direction.east,
      par: 1,
      rules: PuzzleRules(movableBlocks: law),
    );

LevelData _dailyPush() => LevelRepository.parse(
      File('assets/levels/06_daily_push.json').readAsStringSync(),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the lit-stone law binds', () {
    test('with the law on, the beam stops on the stone and lights it', () {
      final level = _pushBoard(law: true);
      final solution = LightSolver(level).solve(level.initialMirrors);
      expect(solution.targetLit, isFalse);
      expect(solution.stopReason, StopReason.block);
      expect(solution.blockedAt, const GridPosition(3, 3));
    });

    test('with the law off, the same stone can never move', () {
      final controller = GameController(
        levels: FixedLevels([_pushBoard(law: false)]),
        saveRepository: const SaveRepository(),
      );
      expect(controller.litStone, isNull);
      controller.tap(const GridPosition(3, 3));
      expect(controller.moves, 0);
      expect(controller.solved, isFalse);
    });

    test('with the law on, one tap slides the lit stone off the path', () {
      final controller = GameController(
        levels: FixedLevels([_pushBoard(law: true)]),
        saveRepository: const SaveRepository(),
      );
      expect(controller.litStone, const GridPosition(3, 3));

      controller.tap(const GridPosition(3, 3));

      expect(controller.moves, 1);
      expect(controller.solved, isTrue);
      expect(controller.level.cellAt(const GridPosition(3, 3)).type,
          CellType.floor);
      expect(controller.level.cellAt(const GridPosition(4, 3)).type,
          CellType.movableBlock);
    });

    test('tapping a stone that is not lit does nothing', () {
      final controller = GameController(
        levels: FixedLevels([_pushBoard(law: true)]),
        saveRepository: const SaveRepository(),
      );
      controller.tap(const GridPosition(1, 1));
      expect(controller.moves, 0);
    });

    test('reset puts the stone back', () {
      final controller = GameController(
        levels: FixedLevels([_pushBoard(law: true)]),
        saveRepository: const SaveRepository(),
      );
      controller.tap(const GridPosition(3, 3));
      controller.reset();
      expect(controller.level.cellAt(const GridPosition(3, 3)).type,
          CellType.movableBlock);
      expect(controller.moves, 0);
      expect(controller.solved, isFalse);
    });

    test('a stone cannot slide into a wall', () {
      final level = LevelData.fromRows(
        id: 'blocked-rail',
        titleAr: 'x',
        titleEn: 'x',
        rows: const [
          '........',
          '........',
          '........',
          '@..v..o.',
          '...#....',
          '........',
          '........',
          '.......D',
        ],
        source: const GridPosition(3, 0),
        sourceDirection: Direction.east,
        rules: const PuzzleRules(movableBlocks: true),
      );
      final controller = GameController(
        levels: FixedLevels([level]),
        saveRepository: const SaveRepository(),
      );
      controller.tap(const GridPosition(3, 3));
      expect(controller.moves, 0);
      expect(controller.level.cellAt(const GridPosition(3, 3)).type,
          CellType.movableBlock);
    });
  });

  group('the daily stone puzzle', () {
    test('carries the law and a stone on a groove', () {
      final level = _dailyPush();
      expect(level.rules.movableBlocks, isTrue);
      expect(level.movableStones, hasLength(1));
      expect(level.cellAt(level.movableStones.first).rail, 2);
    });

    test('is solved by one tap on the lit stone', () {
      final controller = GameController(
        levels: FixedLevels([_dailyPush()]),
        saveRepository: const SaveRepository(),
      );
      final stone = controller.level.movableStones.first;
      expect(controller.litStone, stone);
      controller.tap(stone);
      expect(controller.solved, isTrue);
      expect(controller.moves, 1);
      expect(controller.moves, controller.level.par);
      expect(controller.stars, 3);
    });
  });
}
