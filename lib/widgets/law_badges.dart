import 'package:flutter/material.dart';

import '../core/models/puzzle_rules.dart';
import '../rendering/game_colors.dart';

/// The laws that rule this board, shown as glyphs and never as words.
///
/// A player who walks into a level where the beam may only bounce twice needs
/// to see that before the first tap, not discover it by dying. Each law is one
/// small chip: a bounce limit, a mirror colour, a stone that only moves while
/// lit. No chips means no law, which is the plain game.
class LawBadges extends StatelessWidget {
  const LawBadges({super.key, required this.rules});

  final PuzzleRules rules;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];

    if (rules.maxBounces < 8) {
      chips.add(_LawChip(
        icon: Icons.sync_alt_rounded,
        label: '${rules.maxBounces}',
        accent: GameColors.turquoise,
      ));
    }
    if (rules.coloredMirrors) {
      chips.add(_LawChip(
        icon: Icons.circle,
        label: '',
        accent: rules.beamTint == Tint.lapis
            ? const Color(0xFF5A8BD8)
            : GameColors.light,
      ));
    }
    if (rules.movableBlocks) {
      chips.add(const _LawChip(
        icon: Icons.crop_square_rounded,
        label: '',
        accent: GameColors.sand,
      ));
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < chips.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          chips[i],
        ],
      ],
    );
  }
}

class _LawChip extends StatelessWidget {
  const _LawChip({
    required this.icon,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: GameColors.alpha(accent, 0.10),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: GameColors.alpha(accent, 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: accent),
          if (label.isNotEmpty) ...[
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                color: accent,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
