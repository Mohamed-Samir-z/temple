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

/// Where every tappable thing sits on a 720x1600 portrait screen.
///
/// The screenshot tool reads /tmp/coords.json instead of guessing pixels, so a
/// layout change is one test run away from correct screenshots.
const int campaignLength = 20;

List<LevelData> loadCampaign() => [
      for (final path in LevelRepository.defaultAssetPaths)
        LevelRepository.parse(File(path).readAsStringSync()),
    ];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('probe home tile and board positions at 720x1600', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final campaign = loadCampaign();
    await tester.pumpWidget(TempleApp(
      levels: campaign,
      save: const SaveData(unlockedLevels: campaignLength),
      dailyLevel: LevelRepository.parse(
        File('assets/levels/05_daily_colour.json').readAsStringSync(),
      ),
      dailyLawAr: 'المرايا تعكس لون واحد بس',
      dailyLawEn: 'Mirrors reflect one colour only',
    ));
    await tester.pump();

    final out = <String, dynamic>{'tiles': <String, List<double>>{}};

    // Level tiles are numbered, so the number is the handle.
    final grid = find.byType(GridView);
    for (var n = 1; n <= 8; n++) {
      final tile = find.descendant(of: grid, matching: find.text('$n'));
      if (tile.evaluate().isEmpty) continue;
      final centre = tester.getCenter(tile.first);
      (out['tiles'] as Map<String, List<double>>)['$n'] = [centre.dx, centre.dy];
    }

    final projection = IsometricProjection.fit(
      size: const Size(720, 1600),
      rows: 8,
      cols: 8,
    );
    final daily = LevelRepository.parse(
      File('assets/levels/05_daily_colour.json').readAsStringSync(),
    );
    final cells = <String, List<double>>{};
    for (final level in [...campaign, daily]) {
      for (final cell in level.rotatables) {
        final c = projection.centerOf(cell);
        cells['${level.id}:${cell.row},${cell.col}'] = [c.dx, c.dy];
      }
    }
    final randomDoor = find.byIcon(Icons.shuffle_rounded);
    if (randomDoor.evaluate().isNotEmpty) {
      final centre = tester.getCenter(randomDoor.first);
      out['random'] = [centre.dx, centre.dy];
    }

    final dailyCard = find.text('تحدي اليوم');
    if (dailyCard.evaluate().isNotEmpty) {
      final centre = tester.getCenter(dailyCard.first);
      out['daily'] = [centre.dx, centre.dy];
    }

    out['cells'] = cells;
    out['campaign'] = campaign.length;

    File('/tmp/coords.json').writeAsStringSync(jsonEncode(out));
    expect(cells, isNotEmpty);
    expect((out['tiles'] as Map).isNotEmpty, isTrue);
  });
}
