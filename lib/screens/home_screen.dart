import 'dart:math';

import 'package:flutter/material.dart';

import '../app/strings.dart';
import '../controllers/game_controller.dart';
import '../core/models/level_data.dart';
import '../data/level_source.dart';
import '../data/save_repository.dart';
import '../rendering/game_colors.dart';
import '../widgets/star_row.dart';
import 'game_screen.dart';

/// The menu: today's puzzle, and the endless row of levels.
///
/// There is no "all levels" screen, because there is no end to list. The menu
/// shows exactly what is open: ten rooms past the last one finished.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.strings,
    required this.onToggleLanguage,
    this.dailyLevel,
    this.dailyLawAr = '',
    this.dailyLawEn = '',
  });

  final GameController controller;
  final Strings strings;
  final VoidCallback onToggleLanguage;

  /// Today's puzzle and the law that rules it. Null when no daily is loaded.
  final LevelData? dailyLevel;
  final String dailyLawAr;
  final String dailyLawEn;

  void _openDaily(BuildContext context) {
    final level = dailyLevel;
    if (level == null) return;
    // The daily runs on its own controller, so it never disturbs the campaign.
    final controller = GameController(
      levels: FixedLevels([level]),
      saveRepository: const SaveRepository(),
      save: this.controller.save,
      recordsProgress: false,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          controller: controller,
          strings: strings,
          onToggleLanguage: onToggleLanguage,
        ),
      ),
    );
  }

  /// A door with no number on it: a generated board, checked before it opens.
  void _openRandom(BuildContext context) {
    final number = 21 + Random().nextInt(30);
    final level = controller.levelByNumber(number);
    if (level == null) return;
    final random = GameController(
      levels: FixedLevels([level], startNumber: number),
      saveRepository: const SaveRepository(),
      save: controller.save,
      recordsProgress: false,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          controller: random,
          strings: strings,
          onToggleLanguage: onToggleLanguage,
        ),
      ),
    );
  }

  void _open(BuildContext context, int index) {
    controller.goToLevel(index);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          controller: controller,
          strings: strings,
          onToggleLanguage: onToggleLanguage,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The menu must refresh after a win: new stars, ten new doors.
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final openLevels = controller.levelCount;
    return Scaffold(
      backgroundColor: GameColors.navy,
      body: Container(
        decoration: const BoxDecoration(gradient: GameColors.background),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              _TitleBlock(strings: strings),
              const SizedBox(height: 16),
              if (dailyLevel != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _DailyCard(
                    title: strings.daily,
                    law: strings.isArabic ? dailyLawAr : dailyLawEn,
                    stars: controller.starsForId(dailyLevel!.id),
                    onTap: () => _openDaily(context),
                  ),
                ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  children: [
                    Text(
                      strings.levels,
                      style: TextStyle(
                        color: GameColors.alpha(GameColors.gold, 0.75),
                        fontSize: 12,
                        letterSpacing: 2.4,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$openLevels',
                      style: TextStyle(
                        color: GameColors.alpha(GameColors.turquoise, 0.8),
                        fontSize: 12,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _RandomDoorButton(onTap: () => _openRandom(context)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.86,
                  ),
                  itemCount: openLevels,
                  itemBuilder: (context, index) => _LevelTile(
                    number: index + 1,
                    stars: controller.starsFor(index),
                    current: index == controller.levelIndex,
                    onTap: () => _open(context, index),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onToggleLanguage,
                icon: Icon(Icons.translate_rounded,
                    size: 16, color: GameColors.alpha(GameColors.gold, 0.7)),
                label: Text(
                  strings.language,
                  style: TextStyle(
                    color: GameColors.alpha(GameColors.gold, 0.7),
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }
}

/// The side door: a generated room for whoever wants a harder one than the
/// curve is offering right now.
class _RandomDoorButton extends StatelessWidget {
  const _RandomDoorButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: GameColors.alpha(GameColors.turquoise, 0.10),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: GameColors.alpha(GameColors.turquoise, 0.40),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.casino_rounded, size: 13, color: GameColors.turquoise),
              SizedBox(width: 5),
              Icon(Icons.arrow_forward_rounded,
                  size: 11, color: GameColors.turquoise),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.strings});

  final Strings strings;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                GameColors.alpha(GameColors.light, 0.55),
                GameColors.alpha(GameColors.light, 0.0),
              ],
            ),
          ),
          child: const Icon(Icons.wb_sunny_rounded,
              color: GameColors.light, size: 30),
        ),
        const SizedBox(height: 10),
        Text(
          strings.appName,
          style: const TextStyle(
            color: GameColors.gold,
            fontSize: 36,
            letterSpacing: 10,
            fontWeight: FontWeight.w300,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          strings.tagline,
          style: TextStyle(
            color: GameColors.alpha(GameColors.gold, 0.45),
            fontSize: 11,
            letterSpacing: 4,
          ),
        ),
      ],
    );
  }
}

/// One door. The number is the name of the room.
class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.number,
    required this.stars,
    required this.current,
    required this.onTap,
  });

  final int number;
  final int stars;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = current ? GameColors.turquoise : GameColors.gold;
    return Material(
      color: GameColors.alpha(accent, current ? 0.12 : 0.05),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: GameColors.alpha(accent, current ? 0.55 : 0.22),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$number',
                style: TextStyle(
                  color: accent,
                  fontSize: number > 99 ? 17 : 20,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 5),
              StarRow(stars: stars, size: 8, spacing: 1),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today's puzzle, with the law written under it.
class _DailyCard extends StatelessWidget {
  const _DailyCard({
    required this.title,
    required this.law,
    required this.stars,
    required this.onTap,
  });

  final String title;
  final String law;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: GameColors.alpha(GameColors.turquoise, 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: GameColors.alpha(GameColors.turquoise, 0.45)),
          ),
          child: Row(
            children: [
              const Icon(Icons.wb_twilight_rounded,
                  size: 18, color: GameColors.turquoise),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: GameColors.turquoise,
                        fontSize: 14,
                        letterSpacing: 0.6,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      law,
                      style: TextStyle(
                        color: GameColors.alpha(GameColors.gold, 0.6),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (stars > 0) StarRow(stars: stars, size: 14, spacing: 2),
            ],
          ),
        ),
      ),
    );
  }
}
