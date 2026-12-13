import 'package:flutter/material.dart';

import '../app/strings.dart';
import '../controllers/game_controller.dart';
import '../core/models/level_data.dart';
import '../rendering/game_colors.dart';
import '../data/save_repository.dart';
import '../widgets/star_row.dart';
import 'game_screen.dart';

/// Title and the three puzzles.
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
      levels: [level],
      saveRepository: const SaveRepository(),
      save: this.controller.save,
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
    // The menu must refresh after a win: new stars, a new level unlocked.
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameColors.navy,
      body: Container(
        decoration: const BoxDecoration(gradient: GameColors.background),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              _TitleBlock(strings: strings),
              const Spacer(flex: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    if (dailyLevel != null) ...[
                      _DailyCard(
                        title: strings.daily,
                        law: strings.isArabic ? dailyLawAr : dailyLawEn,
                        stars: controller.starsForId(dailyLevel!.id),
                        onTap: () => _openDaily(context),
                      ),
                      const SizedBox(height: 12),
                    ],
                    for (var i = 0; i < controller.levels.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _LevelCard(
                          index: i,
                          title: strings.levelTitle(
                            controller.levels[i].titleAr,
                            controller.levels[i].titleEn,
                          ),
                          stars: controller.starsFor(i),
                          unlocked: controller.isUnlocked(i),
                          onTap: () => _open(context, i),
                        ),
                      ),
                  ],
                ),
              ),
              const Spacer(flex: 3),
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
              const SizedBox(height: 8),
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
          width: 76,
          height: 76,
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
              color: GameColors.light, size: 34),
        ),
        const SizedBox(height: 14),
        Text(
          strings.appName,
          style: const TextStyle(
            color: GameColors.gold,
            fontSize: 40,
            letterSpacing: 10,
            fontWeight: FontWeight.w300,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          strings.tagline,
          style: TextStyle(
            color: GameColors.alpha(GameColors.gold, 0.45),
            fontSize: 12,
            letterSpacing: 4,
          ),
        ),
      ],
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.index,
    required this.title,
    required this.stars,
    required this.unlocked,
    required this.onTap,
  });

  final int index;
  final String title;
  final int stars;
  final bool unlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = unlocked
        ? GameColors.alpha(GameColors.gold, 0.30)
        : GameColors.alpha(GameColors.stone, 0.22);
    return Material(
      color: GameColors.alpha(GameColors.gold, unlocked ? 0.06 : 0.02),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: unlocked ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Text(
                '${index + 1}',
                style: TextStyle(
                  color: unlocked
                      ? GameColors.turquoise
                      : GameColors.alpha(GameColors.stone, 0.7),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: unlocked
                        ? GameColors.gold
                        : GameColors.alpha(GameColors.stone, 0.7),
                    fontSize: 15,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              if (unlocked)
                StarRow(stars: stars, size: 16, spacing: 2)
              else
                Icon(Icons.lock_outline_rounded,
                    size: 16, color: GameColors.alpha(GameColors.stone, 0.7)),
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
            border: Border.all(color: GameColors.alpha(GameColors.turquoise, 0.45)),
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
