import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/strings.dart';
import 'controllers/game_controller.dart';
import 'core/logic/daily_challenge.dart';
import 'core/models/level_data.dart';
import 'data/level_repository.dart';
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
  final levels = await repository.load();
  final save = await const SaveRepository().load();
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
    levels: levels,
    save: save,
    dailyLevel: dailyLevel,
    dailyLawAr: daily.lawAr,
    dailyLawEn: daily.lawEn,
  ));
}

class TempleApp extends StatefulWidget {
  const TempleApp({
    super.key,
    required this.levels,
    required this.save,
    this.dailyLevel,
    this.dailyLawAr = '',
    this.dailyLawEn = '',
  });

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
  late final GameController _controller = GameController(
    levels: widget.levels,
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
