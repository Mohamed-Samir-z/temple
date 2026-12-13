import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:temple/core/logic/level_generator.dart';
import 'package:temple/core/logic/level_validator.dart';
import 'package:temple/core/models/level_data.dart';
import 'package:temple/data/level_repository.dart';

LevelData _read(String path) =>
    LevelRepository.parse(File(path).readAsStringSync());

void main() {
  group('the generated campaign', () {
    final paths = LevelRepository.defaultAssetPaths;

    test('ships twenty levels', () {
      expect(paths.length, 20);
      for (final path in paths) {
        expect(File(path).existsSync(), isTrue, reason: '$path is missing');
      }
    });

    test('every level is solvable and its par is the optimal taps', () {
      for (final path in paths) {
        final level = _read(path);
        final report = LevelValidator(level).validate();
        expect(report.problems, isEmpty, reason: level.id);
        expect(report.solvable, isTrue, reason: level.id);
        expect(report.minimumTaps, level.par,
            reason: '${level.id} par must be the fewest taps');
        expect(level.par, greaterThan(0), reason: level.id);
      }
    });

    test('every level matches the spec it was asked for', () {
      for (var i = 0; i < paths.length; i++) {
        final spec = campaignCurve[i];
        final level = _read(paths[i]);
        final report = LevelValidator(level).validate();
        expect(report.minimumTaps, inInclusiveRange(spec.minTaps, spec.maxTaps),
            reason: '${level.id} taps');
        expect(level.rotatables.length, spec.mirrorCount,
            reason: '${level.id} mirrors');
        expect(level.rules.maxBounces, spec.maxBounces,
            reason: '${level.id} bounce law');
        expect(level.rules.coloredMirrors, spec.coloredMirrors,
            reason: '${level.id} colour law');
      }
    });

    test('difficulty never goes backwards', () {
      var previous = 0;
      for (final path in paths) {
        final level = _read(path);
        final report = LevelValidator(level).validate();
        final index = int.parse(level.id.split('-').last) - 1;
        final spec = campaignCurve[index];
        final score = Difficulty.score(
          taps: report.minimumTaps,
          elements: spec.elements,
          laws: spec.laws,
        );
        expect(score, greaterThanOrEqualTo(previous),
            reason: '${level.id} is easier than the level before it');
        previous = score;
      }
    });
  });

  group('the generator', () {
    test('the same seed always builds the same board', () {
      const spec = LevelSpec(
        index: 99,
        mirrorCount: 3,
        blockCount: 2,
        minTaps: 3,
        maxTaps: 3,
      );
      final a = const LevelGenerator().generate(spec, seed: 424242);
      final b = const LevelGenerator().generate(spec, seed: 424242);
      expect(a, isNotNull);
      expect(b, isNotNull);
      expect(jsonEncode(a!.json), jsonEncode(b!.json));
    });

    test('a different seed builds a different board', () {
      const spec = LevelSpec(
        index: 99,
        mirrorCount: 3,
        blockCount: 2,
        minTaps: 3,
        maxTaps: 3,
      );
      final a = const LevelGenerator().generate(spec, seed: 1);
      final b = const LevelGenerator().generate(spec, seed: 2);
      expect(jsonEncode(a!.json), isNot(jsonEncode(b!.json)));
    });

    test('it refuses to hand back a board outside the band', () {
      const spec = LevelSpec(
        index: 99,
        mirrorCount: 2,
        blockCount: 0,
        minTaps: 2,
        maxTaps: 2,
      );
      final generated = const LevelGenerator().generate(spec, seed: 7);
      expect(generated, isNotNull);
      expect(generated!.taps, 2);
    });

    test('the endless tail keeps the law and the taps', () {
      for (var number = 21; number <= 40; number += 6) {
        final spec = specForLevel(number);
        final generated = const LevelGenerator(maxAttempts: 4000)
            .generate(spec, seed: seedForLevel(number));
        expect(generated, isNotNull, reason: 'level $number');
        expect(generated!.taps, spec.minTaps, reason: 'level $number');
        expect(generated.validation.problems, isEmpty);
      }
    });

    test('the difficulty band never goes backwards', () {
      var previousMin = 0;
      var previousMax = 0;
      for (var number = 1; number <= 300; number++) {
        final band = difficultyBand(number);
        expect(band.min, greaterThanOrEqualTo(previousMin),
            reason: 'level $number dips below the level before it');
        expect(band.max, greaterThanOrEqualTo(previousMax),
            reason: 'level $number ceiling dips');
        expect(band.min, lessThanOrEqualTo(band.max));
        previousMin = band.min;
        previousMax = band.max;
      }
    });

    test('level 30 is never easier than level 12', () {
      expect(difficultyBand(30).min, greaterThan(difficultyBand(12).max));
    });

    test('a generated board always lands inside its own band', () {
      for (var number = 21; number <= 60; number += 3) {
        final spec = specForLevel(number);
        final generated = const LevelGenerator(maxAttempts: 4000)
            .generate(spec, seed: seedForLevel(number));
        expect(generated, isNotNull, reason: 'level $number');
        final band = difficultyBand(number);
        expect(generated!.difficulty, inInclusiveRange(band.min, band.max),
            reason: 'level $number score ${generated.difficulty}');
      }
    });

    test('a board is never already solved when it is handed over', () {
      for (var number = 21; number <= 30; number++) {
        final spec = specForLevel(number);
        final generated = const LevelGenerator(maxAttempts: 4000)
            .generate(spec, seed: seedForLevel(number));
        expect(generated, isNotNull);
        expect(generated!.taps, greaterThan(0));
      }
    });
  });
}
