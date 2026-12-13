import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:temple/core/models/level_data.dart';
import 'package:temple/data/level_repository.dart';
import 'package:temple/data/save_repository.dart';
import 'package:temple/main.dart';
import 'package:temple/rendering/isometric_projection.dart';

const paths = [
  'assets/levels/01_first_light.json',
  'assets/levels/02_stone.json',
  'assets/levels/03_two_mirrors.json',
];

List<LevelData> loadLevels() =>
    [for (final p in paths) LevelRepository.parse(File(p).readAsStringSync())];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('probe home card positions at 720x1600', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final levels = loadLevels();
    await tester.pumpWidget(TempleApp(
      levels: levels,
      save: const SaveData(unlockedLevels: 3),
      dailyLevel: LevelRepository.parse(
        File('assets/levels/05_daily_colour.json').readAsStringSync(),
      ),
      dailyLawAr: 'المرايا تعكس لون واحد بس',
      dailyLawEn: 'Mirrors reflect one colour only',
    ));
    await tester.pump();

    final out = <String, dynamic>{'cards': <List<double>>[]};
    for (var i = 0; i < levels.length; i++) {
      final centre = tester.getCenter(find.text(levels[i].titleAr));
      (out['cards'] as List).add([centre.dx, centre.dy]);
    }

    final projection = IsometricProjection.fit(
      size: const Size(720, 1600),
      rows: 8,
      cols: 8,
    );
    final cells = <String, List<double>>{};
    for (final level in levels) {
      for (final cell in level.rotatables) {
        final c = projection.centerOf(cell);
        cells['${level.id}:${cell.row},${cell.col}'] = [c.dx, c.dy];
      }
    }
    out['cells'] = cells;
    File('/tmp/coords.json').writeAsStringSync(jsonEncode(out));
  });
}
