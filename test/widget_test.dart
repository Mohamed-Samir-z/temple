import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:temple/app/strings.dart';
import 'package:temple/controllers/game_controller.dart';
import 'package:temple/core/models/direction.dart';
import 'package:temple/core/models/grid_position.dart';
import 'package:temple/core/models/level_data.dart';
import 'package:temple/data/level_source.dart';
import 'package:temple/data/save_repository.dart';
import 'package:temple/main.dart';
import 'package:temple/screens/game_screen.dart';
import 'package:temple/widgets/hud.dart';
import 'package:temple/widgets/level_complete_overlay.dart';

LevelData _level({
  required String id,
  required List<String> rows,
  int par = 1,
  GridPosition source = const GridPosition(4, 0),
  Direction dir = Direction.east,
}) {
  return LevelData.fromRows(
    id: id,
    titleAr: 'مرحلة',
    titleEn: 'Level',
    rows: rows,
    source: source,
    sourceDirection: dir,
    par: par,
  );
}

final levels = [
  _level(
    id: 'first-light',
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
  ),
  _level(
    id: 'stone',
    par: 2,
    source: const GridPosition(3, 0),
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
  ),
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the title screen shows the game name and its puzzles',
      (tester) async {
    await tester.pumpWidget(TempleApp(levels: levels, save: const SaveData()));
    await tester.pump();

    expect(find.text('معبد'), findsOneWidget);
    // The menu is a grid of room numbers, not a list of titles.
    expect(
      find.descendant(of: find.byType(GridView), matching: find.text('1')),
      findsOneWidget,
    );
    expect(find.byType(GridView), findsOneWidget);
  });

  testWidgets('the language switch turns the title into English',
      (tester) async {
    await tester.pumpWidget(TempleApp(levels: levels, save: const SaveData()));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.translate_rounded));
    await tester.pump();

    expect(find.text('Temple'), findsOneWidget);
  });

  testWidgets('tapping a puzzle opens the board with its HUD', (tester) async {
    await tester.pumpWidget(TempleApp(levels: levels, save: const SaveData()));
    await tester.pump();

    await tester.tap(
      find.descendant(of: find.byType(GridView), matching: find.text('1')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.byType(GameHud), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('solving the first puzzle shows the win card', (tester) async {
    final controller = GameController(
      levels: FixedLevels(levels),
      saveRepository: const SaveRepository(),
    );
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: GameScreen(
          controller: controller,
          strings: Strings.ar,
          onToggleLanguage: () {},
        ),
      ),
    ));
    await tester.pump();
    expect(find.byType(LevelCompleteOverlay), findsNothing);

    controller.tap(const GridPosition(4, 4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(controller.solved, isTrue);
    expect(find.byType(LevelCompleteOverlay), findsOneWidget);
  });
}
