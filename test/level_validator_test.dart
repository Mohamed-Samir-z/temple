import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:temple/core/logic/level_validator.dart';
import 'package:temple/core/models/direction.dart';
import 'package:temple/core/models/grid_position.dart';
import 'package:temple/core/models/level_data.dart';
import 'package:temple/data/level_repository.dart';

const _assetPaths = [
  'assets/levels/01_first_light.json',
  'assets/levels/02_stone.json',
  'assets/levels/03_two_mirrors.json',
];

LevelData _shipped(String path) =>
    LevelRepository.parse(File(path).readAsStringSync());

LevelData _level(List<String> rows,
    {GridPosition source = const GridPosition(0, 0),
    Direction dir = Direction.east}) {
  return LevelData.fromRows(
    id: 'check',
    titleAr: 'فحص',
    titleEn: 'Check',
    rows: rows,
    source: source,
    sourceDirection: dir,
  );
}

void main() {
  group('shipped levels are proved solvable before they ship', () {
    for (final path in _assetPaths) {
      test('$path validates', () {
        final level = _shipped(path);
        final report = LevelValidator(level).validate();

        expect(report.problems, isEmpty, reason: report.toString());
        expect(report.solvable, isTrue, reason: report.toString());
        expect(report.solutionCount, greaterThanOrEqualTo(1));
        expect(report.checkedSettings, 1 << level.rotatables.length);
        expect(report.minimumTaps, level.par,
            reason: '${level.id} par must match its shortest solution');
        expect(report.isValid, isTrue);
      });

      test('$path is an 8x8 board with one target and one gate', () {
        final level = _shipped(path);
        expect(level.rowCount, 8);
        expect(level.colCount, 8);
        expect(level.targets, hasLength(1));
        expect(level.doors, hasLength(1));
        expect(level.rotatables, isNotEmpty);
      });
    }

    test('the three levels get harder in order', () {
      final taps = [
        for (final path in _assetPaths)
          LevelValidator(_shipped(path)).validate().minimumTaps,
      ];
      expect(taps, [1, 2, 3]);
    });
  });

  group('LevelValidator catches broken puzzles', () {
    test('a target walled off is reported as unsolvable', () {
      final level = _level(const [
        '@.#o....',
        '...#....',
        '...#....',
        '...#....',
        '...#....',
        '...#....',
        '...#....',
        '...#....',
      ]);
      final report = LevelValidator(level).validate();
      expect(report.solvable, isFalse);
      expect(report.problems, isNotEmpty);
      expect(report.isValid, isFalse);
    });

    test('a puzzle with two answers is accepted, not rejected', () {
      // Either mirror can carry the light to the target.
      // A must be turned to send the light south; the second mirror sits off
      // the path, so both of its states solve the level.
      final level = _level(const [
        '@../....',
        '........',
        '........',
        '...o....',
        '........',
        '........',
        '....../.',
        '.......D',
      ], source: const GridPosition(0, 0));
      final report = LevelValidator(level).validate();
      expect(report.solvable, isTrue);
      expect(report.solutionCount, greaterThanOrEqualTo(2));
      expect(report.isValid, isTrue);
    });

    test('two targets is a problem', () {
      final level = _level(const [
        '@..o..o.',
        '........',
        '........',
        '........',
        '........',
        '........',
        '........',
        '........',
      ]);
      final report = LevelValidator(level).validate();
      expect(report.problems.join(' '), contains('exactly one target'));
    });

    test('no gate is a problem', () {
      final level = _level(const [
        '@..o....',
        '........',
        '........',
        '........',
        '........',
        '........',
        '........',
        '........',
      ]);
      final report = LevelValidator(level).validate();
      expect(report.problems.join(' '), contains('exactly one gate'));
    });

    test('an emitter off the board is a problem', () {
      final level = _level(const [
        '..o.....',
        '........',
        '........',
        '........',
        '........',
        '........',
        '........',
        '....D...',
      ], source: const GridPosition(0, 9));
      final report = LevelValidator(level).validate();
      expect(report.problems.join(' '), contains('outside the board'));
    });
  });
}
