import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:temple/controllers/game_controller.dart';
import 'package:temple/core/logic/level_validator.dart';
import 'package:temple/data/level_catalog.dart';
import 'package:temple/data/level_source.dart';
import 'package:temple/data/save_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LevelCatalog catalog;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    catalog = LevelCatalog();
    await catalog.load();
  });

  group('the endless catalog', () {
    test('the first twenty are the shipped files', () {
      expect(LevelCatalog.campaignLength, 20);
      for (var i = 0; i < 20; i++) {
        expect(catalog.idAt(i), startsWith('gen-'));
        expect(catalog.levelAt(i).par, greaterThan(0));
      }
    });

    test('level 21 and beyond are built from the number alone', () {
      final level = catalog.levelAt(20);
      expect(level.id, 'gen-21');
      final report = LevelValidator(level).validate();
      expect(report.solvable, isTrue);
      expect(report.minimumTaps, level.par);
    });

    test('the same number gives the same board twice', () {
      final first = catalog.levelAt(34);
      final second = catalog.levelAt(34);
      expect(identical(first, second), isTrue);
      expect(first.par, second.par);
      expect(first.rotatables.length, second.rotatables.length);
    });

    test('a generated board is cached for the next launch', () {
      var saved = const <String, String>{};
      final persistent = LevelCatalog(
        persistCache: (cache) async {
          saved = Map<String, String>.of(cache);
        },
      );
      return persistent.load().then((_) {
        final level = persistent.levelAt(25);
        expect(saved.containsKey(level.id), isTrue);
        // A fresh catalog reading that cache does not have to generate again.
        final restored = LevelCatalog(cache: saved);
        return restored.load().then((_) {
          expect(restored.levelAt(25).id, level.id);
          expect(restored.levelAt(25).par, level.par);
        });
      });
    });

    test('building a level is fast enough to do while the door opens', () {
      final watch = Stopwatch()..start();
      for (var i = 20; i < 30; i++) {
        catalog.levelAt(i);
      }
      watch.stop();
      expect(watch.elapsedMilliseconds, lessThan(1500),
          reason: 'ten boards in ${watch.elapsedMilliseconds}ms');
    });
  });

  group('three doors ahead', () {
    test('a new save opens three levels', () {
      final controller = GameController.campaign(
        catalog: catalog,
        saveRepository: const SaveRepository(),
        save: const SaveData(),
      );
      expect(controller.levelCount, SaveRepository.levelsAhead);
      expect(controller.levelNumber, 1);
    });

    test('a random level keeps its own number and records nothing', () {
      final campaign = GameController.campaign(
        catalog: catalog,
        saveRepository: const SaveRepository(),
        save: const SaveData(),
      );
      final level = campaign.levelByNumber(42);
      expect(level, isNotNull);

      final random = GameController(
        levels: FixedLevels([level!], startNumber: 42),
        saveRepository: const SaveRepository(),
        save: campaign.save,
        recordsProgress: false,
      );
      expect(random.levelNumber, 42);

      final report = LevelValidator(level).validate();
      final answer = report.shortestSolution!;
      for (var i = 0; i < answer.length; i++) {
        if (answer[i] != random.mirrors[i]) {
          random.tap(level.rotatables[i]);
        }
      }
      expect(random.solved, isTrue);
      expect(random.starsFor(0), 3);
      // A side room must not move the campaign window.
      expect(random.save.highestCompleted, 0);
    });

    test('winning one level pushes the window by one', () {
      final controller = GameController.campaign(
        catalog: catalog,
        saveRepository: const SaveRepository(),
        save: const SaveData(),
      );
      final before = controller.levelCount;

      // Solve the first board with the answer the validator found.
      final report = LevelValidator(controller.level).validate();
      final answer = report.shortestSolution!;
      for (var i = 0; i < answer.length; i++) {
        if (answer[i] != controller.mirrors[i]) {
          controller.tap(controller.level.rotatables[i]);
        }
      }

      expect(controller.solved, isTrue);
      expect(controller.levelCount, before + 1);
      expect(controller.save.highestCompleted, 1);
      expect(controller.isUnlocked(before), isTrue);
      expect(controller.isUnlocked(before + 1), isFalse);
    });

    test('the window keeps three open past level 30', () {
      final controller = GameController.campaign(
        catalog: catalog,
        saveRepository: const SaveRepository(),
        save: const SaveData(highestCompleted: 30),
      );
      expect(controller.levelCount, 33);
      expect(controller.levelNumber, 1);
      controller.goToLevel(31);
      expect(controller.levelNumber, 32);
      expect(controller.level.id, 'gen-32');
    });
  });
}
