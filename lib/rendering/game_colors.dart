import 'package:flutter/material.dart';

/// Ancient Minimalism: six colours, nothing else.
///
/// navy background, sand floor, pale gold walls, golden light, turquoise for
/// anything the player can act on, stone grey for anything dead.
class GameColors {
  const GameColors._();

  static const Color navy = Color(0xFF0A1622);
  static const Color sand = Color(0xFFCBB07A);
  static const Color gold = Color(0xFFE3CB92);
  static const Color light = Color(0xFFFFC85C);
  static const Color turquoise = Color(0xFF45C8B8);
  static const Color stone = Color(0xFF6C7683);

  static const Color ink = Color(0xFF06101A);

  static const Color sandDark = Color(0xFF9C8659);
  static const Color sandEdge = Color(0xFF8A744A);
  static const Color navyDeep = Color(0xFF050D16);

  static Color alpha(Color c, double a) => c.withValues(alpha: a);

  static const LinearGradient background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0C1B2A), navy, navyDeep],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient wallFace = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [gold, Color(0xFFB79A63)],
  );
}
