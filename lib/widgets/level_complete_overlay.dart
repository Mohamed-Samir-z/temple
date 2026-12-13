import 'package:flutter/material.dart';

import '../app/strings.dart';
import '../rendering/game_colors.dart';
import 'icon_button_round.dart';
import 'star_row.dart';

/// Shown when the eye wakes up. No words during play, so the card is mostly
/// stars and two glyphs.
class LevelCompleteOverlay extends StatelessWidget {
  const LevelCompleteOverlay({
    super.key,
    required this.strings,
    required this.stars,
    required this.moves,
    required this.best,
    required this.isLastLevel,
    required this.onNext,
    required this.onReplay,
  });

  final Strings strings;
  final int stars;
  final int moves;
  final int best;
  final bool isLastLevel;
  final VoidCallback onNext;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: const Alignment(0, 0.66),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 34),
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
        decoration: BoxDecoration(
          color: GameColors.alpha(GameColors.navyDeep, 0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: GameColors.alpha(GameColors.gold, 0.35)),
          boxShadow: [
            BoxShadow(
              color: GameColors.alpha(GameColors.light, 0.18),
              blurRadius: 26,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StarRow(stars: stars, size: 30, spacing: 10),
            const SizedBox(height: 6),
            Text(
              '${strings.moves} $moves · ${strings.best} $best',
              style: TextStyle(
                color: GameColors.alpha(GameColors.gold, 0.55),
                fontSize: 11,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              strings.solved,
              style: TextStyle(
                color: GameColors.alpha(GameColors.gold, 0.85),
                fontSize: 13,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RoundIconButton(
                  icon: Icons.replay_rounded,
                  onTap: onReplay,
                  tooltip: strings.replay,
                ),
                const SizedBox(width: 18),
                RoundIconButton(
                  icon: isLastLevel
                      ? Icons.grid_view_rounded
                      : Icons.arrow_forward_rounded,
                  onTap: onNext,
                  accent: true,
                  tooltip: isLastLevel ? strings.levels : strings.next,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
