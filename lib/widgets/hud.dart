import 'package:flutter/material.dart';

import '../app/strings.dart';
import '../core/models/level_data.dart';
import '../rendering/game_colors.dart';
import 'icon_button_round.dart';
import 'law_badges.dart';
import 'star_row.dart';

/// Top bar: back, level name, reset, sound, language.
class GameHud extends StatelessWidget {
  const GameHud({
    super.key,
    required this.strings,
    required this.level,
    required this.levelNumber,
    required this.moves,
    required this.stars,
    required this.best,
    required this.soundEnabled,
    required this.onBack,
    required this.onReset,
    required this.onToggleSound,
    required this.onToggleLanguage,
  });

  final Strings strings;
  final LevelData level;

  /// The number of the room the player is standing in. With levels that never
  /// end, the number is the map.
  final int levelNumber;
  final int moves;
  final int stars;
  final int best;
  final bool soundEnabled;
  final VoidCallback onBack;
  final VoidCallback onReset;
  final VoidCallback onToggleSound;
  final VoidCallback onToggleLanguage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          RoundIconButton(
            icon: Icons.grid_view_rounded,
            onTap: onBack,
            tooltip: strings.levels,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: GameColors.alpha(GameColors.turquoise, 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: GameColors.alpha(GameColors.turquoise, 0.45),
                        ),
                      ),
                      child: Text(
                        '$levelNumber',
                        style: const TextStyle(
                          color: GameColors.turquoise,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        strings.levelTitle(level.titleAr, level.titleEn),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: GameColors.gold,
                          fontSize: 15,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    StarRow(stars: stars, size: 12, spacing: 1),
                    const SizedBox(width: 8),
                    Text(
                      '${strings.moves} $moves · ${strings.best} $best',
                      style: TextStyle(
                        color: GameColors.alpha(GameColors.gold, 0.55),
                        fontSize: 11,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(width: 8),
                    LawBadges(rules: level.rules),
                  ],
                ),
              ],
            ),
          ),
          RoundIconButton(
            icon: Icons.refresh_rounded,
            onTap: onReset,
            tooltip: strings.reset,
          ),
          const SizedBox(width: 8),
          RoundIconButton(
            icon: soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            onTap: onToggleSound,
            tooltip: strings.sound,
          ),
          const SizedBox(width: 8),
          RoundIconButton(
            icon: Icons.translate_rounded,
            onTap: onToggleLanguage,
            tooltip: strings.language,
          ),
        ],
      ),
    );
  }
}
