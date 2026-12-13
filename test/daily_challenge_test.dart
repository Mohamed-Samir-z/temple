import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:temple/core/logic/daily_challenge.dart';
import 'package:temple/core/logic/level_validator.dart';
import 'package:temple/core/models/direction.dart';
import 'package:temple/core/models/grid_position.dart';
import 'package:temple/core/models/level_data.dart';
import 'package:temple/core/models/puzzle_rules.dart';
import 'package:temple/data/level_repository.dart';

const _dailyRows = [
  '........',
  '.b......',
  '........',
  '@../....',
  '........',
  '........',
  '.../..o.',
  '.......D',
];

LevelData _daily() => LevelRepository.parse(
      File('assets/levels/04_daily.json').readAsStringSync(),
    );

LevelData _dailyWith(int maxBounces) => LevelData.fromRows(
      id: 'daily-reflection',
      titleAr: 'تحدي اليوم',
      titleEn: 'Daily',
      rows: _dailyRows,
      source: const GridPosition(3, 0),
      sourceDirection: Direction.east,
      par: 2,
      rules: PuzzleRules(maxBounces: maxBounces),
    );

void main() {
  group('DailyChallenge', () {
    test('the same day gives the same puzzle and law', () {
      const challenge = DailyChallenge();
      final morning = challenge.forDate(DateTime.utc(2026, 12, 13, 6));
      final night = challenge.forDate(DateTime.utc(2026, 12, 13, 23));
      expect(morning.assetPath, night.assetPath);
      expect(morning.lawEn, night.lawEn);
    });

    test('days are counted in UTC so everyone flips together', () {
      expect(DailyChallenge.dayNumber(DateTime.utc(2026, 12, 13, 0, 1)),
          DailyChallenge.dayNumber(DateTime.utc(2026, 12, 13, 23, 59)));
      expect(
        DailyChallenge.dayNumber(DateTime.utc(2026, 12, 14)) -
            DailyChallenge.dayNumber(DateTime.utc(2026, 12, 13)),
        1,
      );
    });

    test('a bigger pool rotates day by day and comes back round', () {
      const challenge = DailyChallenge(pool: [
        DailyPuzzle(assetPath: 'a.json', lawAr: 'أ', lawEn: 'A'),
        DailyPuzzle(assetPath: 'b.json', lawAr: 'ب', lawEn: 'B'),
        DailyPuzzle(assetPath: 'c.json', lawAr: 'ج', lawEn: 'C'),
      ]);
      final start = DateTime.utc(2026, 12, 13);
      final seen = <String>{};
      for (var i = 0; i < 3; i++) {
        seen.add(challenge.forDate(start.add(Duration(days: i))).assetPath);
      }
      expect(seen, hasLength(3), reason: 'three days must give three puzzles');
      expect(challenge.forDate(start.add(const Duration(days: 3))).assetPath,
          challenge.forDate(start).assetPath);
    });

    test('an empty pool is an error, not a silent default', () {
      expect(() => const DailyChallenge(pool: []).forDate(DateTime.utc(2026)),
          throwsStateError);
    });
  });

  group('the daily puzzle itself', () {
    test('is an 8x8 board with one target and one gate', () {
      final level = _daily();
      expect(level.rowCount, 8);
      expect(level.colCount, 8);
      expect(level.targets, hasLength(1));
      expect(level.doors, hasLength(1));
    });

    test('carries the changing law: two bounces only', () {
      expect(_daily().rules.maxBounces, 2);
    });

    test('is solvable under that law, within par', () {
      final report = LevelValidator(_daily()).validate();
      expect(report.problems, isEmpty, reason: report.toString());
      expect(report.solvable, isTrue);
      expect(report.minimumTaps, 2);
      expect(report.minimumTaps, _daily().par);
    });

    test('the law actually binds: with one bounce the same board fails', () {
      expect(LevelValidator(_dailyWith(1)).validate().solvable, isFalse);
      expect(LevelValidator(_dailyWith(2)).validate().solvable, isTrue);
    });
  });
}
