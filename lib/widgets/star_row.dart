import 'package:flutter/material.dart';

import '../rendering/game_colors.dart';

/// Three stars, filled from the left. Used on the win card and level cards.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 22, this.spacing = 6});

  final int stars;
  final double size;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: spacing / 2),
            child: Icon(
              i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: i < stars
                  ? GameColors.light
                  : GameColors.alpha(GameColors.gold, 0.35),
            ),
          ),
      ],
    );
  }
}
