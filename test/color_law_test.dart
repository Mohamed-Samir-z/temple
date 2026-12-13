import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:temple/core/logic/daily_challenge.dart';
import 'package:temple/core/logic/level_validator.dart';
import 'package:temple/core/logic/light_solver.dart';
import 'package:temple/core/models/direction.dart';
import 'package:temple/core/models/grid_position.dart';
import 'package:temple/core/models/level_data.dart';
import 'package:temple/core/models/light_ray.dart';
import 'package:temple/core/models/mirror_state.dart';
import 'package:temple/core/models/puzzle_rules.dart';
import 'package:temple/data/level_repository.dart';

/// A board where the only route to the eye runs through one mirror, and that
/// mirror is coloured. Turn the law on and the same board dies.
LevelData _boardWithColouredMirror({required bool law, required int tint}) {
  return LevelData.fromRows(
    id: 'colour-probe',
    titleAr: 'اختبار',
    titleEn: 'Probe',
    rows: const [
      '@..\\....',
      '........',
      '........',
      '...o....',
      '........',
      '........',
      '........',
      '.......D',
    ],
    source: const GridPosition(0, 0),
    sourceDirection: Direction.east,
    rules: PuzzleRules(coloredMirrors: law, beamTint: Tint.amber),
    tints: {'0,3': tint},
  );
}

void main() {
  group('the one-colour law binds', () {
    test('with the law off, a lapis mirror still reflects', () {
      final level = _boardWithColouredMirror(law: false, tint: Tint.lapis);
      final solution = LightSolver(level).solve(level.initialMirrors);
      expect(solution.targetLit, isTrue);
      expect(solution.stopReason, StopReason.target);
    });

    test('with the law on, the same lapis mirror swallows the beam', () {
      final level = _boardWithColouredMirror(law: true, tint: Tint.lapis);
      final solution = LightSolver(level).solve(level.initialMirrors);
      expect(solution.targetLit, isFalse);
      expect(solution.stopReason, StopReason.colorBlocked);
      expect(solution.blockedAt, const GridPosition(0, 3));
    });

    test('a mirror of the beam colour keeps working under the law', () {
      final level = _boardWithColouredMirror(law: true, tint: Tint.amber);
      expect(LightSolver(level).solve(level.initialMirrors).targetLit, isTrue);
    });

    test('a plain mirror keeps working under the law', () {
      final level = _boardWithColouredMirror(law: true, tint: Tint.plain);
      expect(LightSolver(level).solve(level.initialMirrors).targetLit, isTrue);
    });

    test('the law changes the answer, so the validator sees it too', () {
      final off = LevelValidator(_boardWithColouredMirror(law: false, tint: Tint.lapis))
          .validate();
      final on = LevelValidator(_boardWithColouredMirror(law: true, tint: Tint.lapis))
          .validate();
      expect(off.solvable, isTrue);
      expect(on.solvable, isFalse);
      expect(on.problems, isNotEmpty);
    });
  });

  group('the daily colour puzzle', () {
    LevelData dailyLevel() => LevelRepository.parse(
          File('assets/levels/05_daily_colour.json').readAsStringSync(),
        );

    test('carries the colour law and a coloured mirror', () {
      final level = dailyLevel();
      expect(level.rules.coloredMirrors, isTrue);
      final tints = [
        for (final row in level.grid)
          for (final cell in row) cell.tint,
      ];
      expect(tints, contains(Tint.lapis));
      expect(tints, contains(Tint.amber));
    });

    test('is solvable under the law, in two taps', () {
      final report = LevelValidator(dailyLevel()).validate();
      expect(report.problems, isEmpty, reason: report.toString());
      expect(report.minimumTaps, 2);
      expect(report.minimumTaps, dailyLevel().par);
    });

    test('the lapis mirror is the trap: aiming at it ends the beam', () {
      final level = dailyLevel();
      // A stays as it starts, so the beam is sent south into the lapis mirror.
      final solution = LightSolver(level).solve(level.initialMirrors);
      expect(solution.targetLit, isFalse);
      expect(solution.stopReason, StopReason.colorBlocked);
    });

    test('the daily pool holds three laws and rotates between them', () {
      const challenge = DailyChallenge();
      final start = DateTime.utc(2026, 12, 13);
      final paths = {
        for (var i = 0; i < 3; i++)
          challenge.forDate(start.add(Duration(days: i))).assetPath,
      };
      expect(paths, hasLength(3));
      expect(DailyChallenge.defaultPool.length, 3);
    });
  });

  group('mirror parsing keeps colours', () {
    test('tints are attached to the right cells', () {
      final level = _boardWithColouredMirror(law: true, tint: Tint.lapis);
      expect(level.cellAt(const GridPosition(0, 3)).tint, Tint.lapis);
      expect(level.cellAt(const GridPosition(0, 3)).mirror, MirrorState.backslash);
      expect(level.cellAt(const GridPosition(0, 1)).tint, Tint.plain);
    });
  });
}
