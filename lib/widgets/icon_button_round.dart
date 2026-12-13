import 'package:flutter/material.dart';

import '../rendering/game_colors.dart';

/// A quiet round button. Icon only, so the game stays wordless.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.accent = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: GameColors.alpha(GameColors.gold, accent ? 0.16 : 0.08),
      shape: const CircleBorder(
        side: BorderSide(color: Color(0x22E3CB92), width: 1),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            icon,
            size: 20,
            color: accent ? GameColors.turquoise : GameColors.gold,
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
