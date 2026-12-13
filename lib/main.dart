import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/strings.dart';
import 'controllers/game_controller.dart';
import 'core/logic/daily_challenge.dart';
import 'core/models/level_data.dart';
import 'data/level_catalog.dart';
import 'data/level_repository.dart';
import 'data/level_source.dart';
import 'data/save_repository.dart';
import 'rendering/game_colors.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  const repository = LevelRepository();
  final save = await const SaveRepository().load();
  var liveSave = save;

  // The catalog holds the twenty generated campaign boards plus every level
  // after them, which it builds on demand from the level number.
  final catalog = LevelCatalog(
    repository: repository,
    cache: save.levelCache,
    persistCache: (cache) async {
      liveSave = liveSave.copyWith(levelCache: cache);
      await const SaveRepository().save(liveSave);
    },
  );
  await catalog.load();
  // On the web, ?law=1 previews a specific daily law (used by the docs page
  // and the screenshot tool). Without it, the calendar decides.
  const challenge = DailyChallenge();
  var daily = challenge.today();
  if (kIsWeb) {
    final preview = int.tryParse(Uri.base.queryParameters['law'] ?? '');
    if (preview != null && preview >= 0 && preview < challenge.pool.length) {
      daily = challenge.forDate(
        DateTime.utc(2026, 1, 1).add(Duration(days: preview)),
      );
    }
  }
  final dailyLevel = await repository.loadOne(daily.assetPath);

  runApp(TempleApp(
    catalog: catalog,
    save: save,
    dailyLevel: dailyLevel,
    dailyLawAr: daily.lawAr,
    dailyLawEn: daily.lawEn,
  ));
}

class TempleApp extends StatefulWidget {
  const TempleApp({
    super.key,
    this.catalog,
    this.levels = const [],
    required this.save,
    this.dailyLevel,
    this.dailyLawAr = '',
    this.dailyLawEn = '',
  });

  /// The endless campaign. When null, the app runs the fixed [levels] list,
  /// which is what the tests use.
  final LevelCatalog? catalog;
  final List<LevelData> levels;
  final SaveData save;
  final LevelData? dailyLevel;
  final String dailyLawAr;
  final String dailyLawEn;

  @override
  State<TempleApp> createState() => _TempleAppState();
}

class _TempleAppState extends State<TempleApp> {
  final ValueNotifier<bool> _arabic = ValueNotifier<bool>(true);
  late final GameController _controller = widget.catalog == null
      ? GameController(
          levels: FixedLevels(widget.levels),
          saveRepository: const SaveRepository(),
          save: widget.save,
        )
      : GameController.campaign(
          catalog: widget.catalog!,
          saveRepository: const SaveRepository(),
          save: widget.save,
        );

  @override
  void dispose() {
    _controller.dispose();
    _arabic.dispose();
    super.dispose();
  }

  void _toggleLanguage() => _arabic.value = !_arabic.value;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Temple',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: GameColors.navy,
        colorScheme: ColorScheme.fromSeed(
          seedColor: GameColors.turquoise,
          brightness: Brightness.dark,
        ),
      ),
      home: ValueListenableBuilder<bool>(
        valueListenable: _arabic,
        builder: (context, isArabic, _) {
          final strings = Strings(isArabic);
          return Directionality(
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: HomeScreen(
              controller: _controller,
              strings: strings,
              onToggleLanguage: _toggleLanguage,
              dailyLevel: widget.dailyLevel,
              dailyLawAr: widget.dailyLawAr,
              dailyLawEn: widget.dailyLawEn,
            ),
          );
        },
      ),
    );
  }
}
