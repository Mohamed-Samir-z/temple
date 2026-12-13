import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:temple/controllers/game_controller.dart';
import 'package:temple/data/level_source.dart';
import 'package:temple/core/models/direction.dart';
import 'package:temple/core/models/grid_position.dart';
import 'package:temple/core/models/level_data.dart';
import 'package:temple/data/save_repository.dart';

LevelData _level(String id, {int par = 1, GridPosition source = const GridPosition(4, 0)}) {
  return LevelData.fromRows(
    id: id,
    titleAr: 'مرحلة',
    titleEn: 'Level',
    par: par,
    rows: const [
      '....o...',
      '........',
      '........',
      '........',
      '@...\\...',
      '........',
      '........',
      '....D...',
    ],
    source: source,
    sourceDirection: Direction.east,
  );
}

LevelData _stoneLevel() => LevelData.fromRows(
      id: 'stone',
      titleAr: 'الحجر',
      titleEn: 'Stone',
      par: 2,
      rows: const [
        '..b.....',
        '........',
        '........',
        '@./.....',
        '........',
        '../...o.',
        '........',
        '.....D..',
      ],
      source: const GridPosition(3, 0),
      sourceDirection: Direction.east,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('GameController', () {
    test('a tap turns the mirror, fires the beam and counts the move', () {
      final controller = GameController(
        levels: FixedLevels([_level('a'), _level('b')]),
        saveRepository: const SaveRepository(),
      );
      expect(controller.solved, isFalse);
      expect(controller.moves, 0);

      controller.tap(const GridPosition(4, 4));

      expect(controller.moves, 1);
      expect(controller.solved, isTrue);
      expect(controller.mirrors.first,
          controller.level.initialMirrors.first.toggled);
      expect(controller.solution.targetLit, isTrue);
    });

    test('tapping empty floor or a wall changes nothing', () {
      final controller = GameController(
        levels: FixedLevels([_level('a')]),
        saveRepository: const SaveRepository(),
      );
      controller.tap(const GridPosition(0, 0));
      controller.tap(const GridPosition(2, 2));
      expect(controller.moves, 0);
    });

    test('reset puts the mirrors back and zeroes the moves', () {
      final controller = GameController(
        levels: FixedLevels([_level('a')]),
        saveRepository: const SaveRepository(),
      );
      controller.tap(const GridPosition(4, 4));
      controller.reset();
      expect(controller.moves, 0);
      expect(controller.solved, isFalse);
    });

    test('solving records stars and moves the window forward', () {
      final controller = GameController(
        levels: FixedLevels([_level('a'), _level('b')]),
        saveRepository: const SaveRepository(),
      );
      controller.tap(const GridPosition(4, 4));

      expect(controller.stars, 3);
      expect(controller.save.isCompleted('a'), isTrue);
      expect(controller.save.starsFor('a'), 3);
      expect(controller.save.highestCompleted, 1);
      expect(controller.starsFor(0), 3);
      expect(controller.hasNext, isTrue);
    });

    test('extra moves cost stars', () {
      // Two mirrors, par 2: fiddling with one before solving costs stars even
      // though the answer ends up the same.
      final controller = GameController(
        levels: FixedLevels([_stoneLevel()]),
        saveRepository: const SaveRepository(),
      );
      const mirrorA = GridPosition(3, 2);
      const mirrorB = GridPosition(5, 2);

      controller.tap(mirrorA);
      controller.tap(mirrorB);
      expect(controller.solved, isTrue);
      expect(controller.moves, 2);
      expect(controller.stars, 3);

      controller.reset();
      for (var i = 0; i < 5; i++) {
        controller.tap(mirrorB); // wasted turns
      }
      controller.tap(mirrorA);
      expect(controller.solved, isTrue);
      expect(controller.moves, 6);
      expect(controller.stars, 1);
    });

    test('taps are ignored once the puzzle is solved', () {
      final controller = GameController(
        levels: FixedLevels([_level('a')]),
        saveRepository: const SaveRepository(),
      );
      controller.tap(const GridPosition(4, 4));
      final moves = controller.moves;
      controller.tap(const GridPosition(4, 4));
      expect(controller.moves, moves);
    });

    test('the sound setting is remembered', () async {
      final controller = GameController(
        levels: FixedLevels([_level('a')]),
        saveRepository: const SaveRepository(),
      );
      expect(controller.soundEnabled, isTrue);
      await controller.setSoundEnabled(false);
      expect(controller.soundEnabled, isFalse);
      expect(controller.save.soundEnabled, isFalse);
    });

    test('the beam is solved once per tap, not per rebuild', () {
      final controller = GameController(
        levels: FixedLevels([_level('a')]),
        saveRepository: const SaveRepository(),
      );
      final before = controller.solution;
      expect(identical(controller.solution, before), isTrue);
      controller.tap(const GridPosition(4, 4));
      expect(identical(controller.solution, before), isFalse);
    });
  });

  group('SaveRepository', () {
    test('round-trips a save', () async {
      const repository = SaveRepository();
      await repository.save(const SaveData(
        highestCompleted: 1,
        completedLevels: {'a'},
        levelStars: {'a': 3},
        soundEnabled: false,
      ));

      final loaded = await repository.load();
      expect(loaded.highestCompleted, 1);
      // Ten doors stay open past the furthest win.
      expect(loaded.unlockedLevels, 1 + SaveRepository.levelsAhead);
      expect(loaded.completedLevels, {'a'});
      expect(loaded.starsFor('a'), 3);
      expect(loaded.soundEnabled, isFalse);
      expect(loaded.saveVersion, SaveRepository.currentVersion);
    });

    test('an empty save starts at the first level with sound on', () async {
      final loaded = await const SaveRepository().load();
      expect(loaded.highestCompleted, 0);
      expect(loaded.unlockedLevels, SaveRepository.levelsAhead);
      expect(loaded.completedLevels, isEmpty);
      expect(loaded.soundEnabled, isTrue);
    });

    test('a newer save version is not clobbered', () async {
      SharedPreferences.setMockInitialValues({
        SaveRepository.keyVersion: SaveRepository.currentVersion + 5,
        SaveRepository.keyUnlocked: 9,
      });
      final loaded = await const SaveRepository().load();
      expect(loaded.unlockedLevels, 1);
    });
  });
}
