/// Mirror colours. Plain mirrors work under every law.
class Tint {
  const Tint._();

  static const int plain = 0;
  static const int amber = 1;
  static const int lapis = 2;

  static int? parse(String? raw) {
    switch (raw) {
      case 'amber':
        return amber;
      case 'lapis':
        return lapis;
      case 'plain':
        return plain;
      default:
        return null;
    }
  }

  static String name(int tint) => switch (tint) {
        amber => 'amber',
        lapis => 'lapis',
        _ => 'plain',
      };
}

/// Per-level rules. The daily challenge will swap these later.
class PuzzleRules {
  const PuzzleRules({
    this.maxBounces = 8,
    this.coloredMirrors = false,
    this.beamTint = Tint.amber,
    this.movableBlocks = false,
  });

  /// How many times one beam may bounce before it dies out.
  final int maxBounces;

  /// The daily law "mirrors reflect one colour only": a mirror of another
  /// colour swallows the beam instead of reflecting it.
  final bool coloredMirrors;

  /// The colour of the sun itself.
  final int beamTint;

  /// The daily law "stones move only while lit": a stone the player can slide
  /// along its groove, but only while the beam is resting on it.
  final bool movableBlocks;

  factory PuzzleRules.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PuzzleRules();
    return PuzzleRules(
      maxBounces: (json['maxBounces'] as num?)?.toInt() ?? 8,
      coloredMirrors: json['coloredMirrors'] as bool? ?? false,
      beamTint: Tint.parse(json['beamTint'] as String?) ?? Tint.amber,
      movableBlocks: json['movableBlocks'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'maxBounces': maxBounces,
        'coloredMirrors': coloredMirrors,
        'beamTint': Tint.name(beamTint),
        'movableBlocks': movableBlocks,
      };
}
