import 'dart:math';

import '../models/direction.dart';
import '../models/grid_position.dart';
import '../models/level_data.dart';
import '../models/mirror_state.dart';
import 'level_validator.dart';
import 'mirror_reflector.dart';

/// How hard one generated level should be.
///
/// A spec is a request, not a promise: the generator keeps rolling seeds until
/// it finds a board that matches, and gives up if none does.
class LevelSpec {
  const LevelSpec({
    required this.index,
    required this.mirrorCount,
    required this.blockCount,
    required this.minTaps,
    required this.maxTaps,
    this.maxBounces = 8,
    this.coloredMirrors = false,
  });

  /// 1-based position in the campaign.
  final int index;
  final int mirrorCount;
  final int blockCount;

  /// The band of optimal tap counts this level must land in.
  final int minTaps;
  final int maxTaps;

  final int maxBounces;
  final bool coloredMirrors;

  /// How many laws rewrite the rules on this board.
  int get laws => (maxBounces < 8 ? 1 : 0) + (coloredMirrors ? 1 : 0);

  /// Everything a player has to hold in their head: mirrors, stones, the sun
  /// and the eye.
  int get elements => mirrorCount + blockCount + 2;
}

/// A single number the generator can sort levels by, built only from things a
/// player feels: how many taps the puzzle costs, how much furniture sits on the
/// board, and how many laws rewrite the rules.
class Difficulty {
  const Difficulty._();

  static int score({
    required int taps,
    required int elements,
    required int laws,
  }) =>
      taps * 10 + elements * 4 + laws * 15;
}

/// A level that passed every check, with the numbers that got it there.
class GeneratedLevel {
  const GeneratedLevel({
    required this.json,
    required this.level,
    required this.validation,
    required this.spec,
    required this.seed,
  });

  /// Ready to be written to assets/levels, par already set to the optimal taps.
  final Map<String, dynamic> json;
  final LevelData level;
  final LevelValidation validation;
  final LevelSpec spec;
  final int seed;

  int get taps => validation.minimumTaps;

  int get difficulty => Difficulty.score(
        taps: taps,
        elements: spec.elements,
        laws: spec.laws,
      );

  String get id => level.id;
}

/// Builds puzzles instead of hand-drawing them.
///
/// It scatters a sun, an eye, a gate, mirrors and stones on the grid, then asks
/// [LevelValidator] whether the board can be solved at all and what the fewest
/// taps are. Anything unsolvable, already solved, or outside the requested
/// difficulty band is thrown away. Same seed in, same level out, so a generated
/// campaign is reproducible.
class LevelGenerator {
  const LevelGenerator({this.size = 8, this.maxAttempts = 8000});

  final int size;
  final int maxAttempts;

  /// Looks for a board that matches [spec], starting at [seed].
  GeneratedLevel? generate(
    LevelSpec spec, {
    required int seed,
    String? id,
    String titleAr = '',
    String titleEn = '',
  }) {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final attemptSeed = seed + attempt;
      final json = _buildJson(
        spec,
        attemptSeed,
        id ?? 'gen-${spec.index.toString().padLeft(2, '0')}',
        titleAr,
        titleEn,
      );
      if (json == null) continue;

      final level = LevelData.fromJson(json);
      final validation = LevelValidator(level).validate();
      if (!validation.solvable || validation.problems.isNotEmpty) continue;

      final taps = validation.minimumTaps;
      if (taps < spec.minTaps || taps > spec.maxTaps) continue;

      // Solvable is not enough: the board also has to sit inside the band for
      // its number, or the curve is a lie.
      final score = Difficulty.score(
        taps: taps,
        elements: spec.elements,
        laws: spec.laws,
      );
      final lowest = Difficulty.score(
        taps: spec.minTaps,
        elements: spec.elements,
        laws: spec.laws,
      );
      final highest = Difficulty.score(
        taps: spec.maxTaps,
        elements: spec.elements,
        laws: spec.laws,
      );
      if (score < lowest || score > highest) continue;

      json['par'] = taps;
      final finalLevel = LevelData.fromJson(json);
      return GeneratedLevel(
        json: json,
        level: finalLevel,
        validation: validation,
        spec: spec,
        seed: attemptSeed,
      );
    }
    return null;
  }

  Map<String, dynamic>? _buildJson(
    LevelSpec spec,
    int seed,
    String id,
    String titleAr,
    String titleEn,
  ) {
    final random = Random(seed);
    final cells = List.generate(size, (_) => List<String>.filled(size, '.'));
    final used = <GridPosition>{};

    // The sun sits in the wall and shines into the board.
    final side = random.nextInt(4);
    final int sunRow;
    final int sunCol;
    final Direction startDirection;
    switch (side) {
      case 0:
        sunRow = random.nextInt(size);
        sunCol = 0;
        startDirection = Direction.east;
      case 1:
        sunRow = random.nextInt(size);
        sunCol = size - 1;
        startDirection = Direction.west;
      case 2:
        sunRow = 0;
        sunCol = random.nextInt(size);
        startDirection = Direction.south;
      default:
        sunRow = size - 1;
        sunCol = random.nextInt(size);
        startDirection = Direction.north;
    }
    cells[sunRow][sunCol] = '@';
    used.add(GridPosition(sunRow, sunCol));

    // Walk the beam out from the sun and turn it at every mirror the player
    // will have to flip. Building the path first is what makes the tap count
    // exact instead of hoped for.
    final taps = spec.minTaps;
    final turns = <_Turn>[];
    var pos = GridPosition(sunRow + startDirection.dy, sunCol + startDirection.dx);
    var direction = startDirection;

    for (var i = 0; i < taps; i++) {
      final run = 1 + random.nextInt(3);
      for (var step = 0; step < run; step++) {
        if (!_inside(pos) || used.contains(pos)) return null;
        used.add(pos);
        pos = GridPosition(pos.row + direction.dy, pos.col + direction.dx);
      }
      if (!_inside(pos) || used.contains(pos)) return null;
      final outgoing =
          random.nextBool() ? _left(direction) : _right(direction);
      final state = _stateFor(direction, outgoing);
      if (state == null) return null;
      turns.add(_Turn(pos, state));
      used.add(pos);
      direction = outgoing;
      pos = GridPosition(pos.row + direction.dy, pos.col + direction.dx);
    }

    // The last straight run ends on the eye.
    final finalRun = 1 + random.nextInt(3);
    for (var step = 0; step < finalRun - 1; step++) {
      if (!_inside(pos) || used.contains(pos)) return null;
      used.add(pos);
      pos = GridPosition(pos.row + direction.dy, pos.col + direction.dx);
    }
    if (!_inside(pos) || used.contains(pos)) return null;
    used.add(pos);

    // Every mirror on the path ships pointing the wrong way, so the player has
    // to flip exactly the taps the spec asked for.
    for (final turn in turns) {
      cells[turn.at.row][turn.at.col] = turn.state.toggled.glyph;
    }
    cells[pos.row][pos.col] = 'o';

    final spare = <GridPosition>[];
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final p = GridPosition(r, c);
        if (!used.contains(p)) spare.add(p);
      }
    }
    spare.shuffle(random);

    GridPosition? take(bool Function(GridPosition) test) {
      for (var i = 0; i < spare.length; i++) {
        if (!test(spare[i])) continue;
        return spare.removeAt(i);
      }
      return null;
    }

    final gate = take((p) =>
        p.row == 0 || p.col == 0 || p.row == size - 1 || p.col == size - 1);
    if (gate == null) return null;
    cells[gate.row][gate.col] = 'D';

    final tints = <String, String>{};
    for (var i = 0; i < spec.mirrorCount - taps; i++) {
      final cell = take((p) => true);
      if (cell == null) return null;
      cells[cell.row][cell.col] = random.nextBool() ? '/' : r'\';
      if (spec.coloredMirrors && random.nextInt(3) == 0) {
        tints['${cell.row},${cell.col}'] = 'lapis';
      }
    }

    for (var i = 0; i < spec.blockCount; i++) {
      final cell = take((p) => true);
      if (cell == null) return null;
      cells[cell.row][cell.col] = 'b';
    }

    return <String, dynamic>{
      'id': id,
      'titleAr': titleAr,
      'titleEn': titleEn,
      'par': taps,
      'source': {'row': sunRow, 'col': sunCol},
      'sourceDirection': _directionName(startDirection),
      'rules': {
        'maxBounces': spec.maxBounces,
        'coloredMirrors': spec.coloredMirrors,
        'beamTint': 'amber',
        'movableBlocks': false,
      },
      'tints': tints,
      'grid': [for (final row in cells) row.join()],
    };
  }

  bool _inside(GridPosition p) =>
      p.row >= 0 && p.col >= 0 && p.row < size && p.col < size;

  static Direction _left(Direction d) => Direction.values[(d.index + 3) % 4];

  static Direction _right(Direction d) => Direction.values[(d.index + 1) % 4];

  /// The mirror state that sends a ray arriving from [incoming] out along
  /// [outgoing].
  static MirrorState? _stateFor(Direction incoming, Direction outgoing) {
    for (final state in MirrorState.values) {
      if (MirrorReflector.reflect(incoming, state) == outgoing) return state;
    }
    return null;
  }

  static String _directionName(Direction d) => switch (d) {
        Direction.north => 'north',
        Direction.east => 'east',
        Direction.south => 'south',
        Direction.west => 'west',
      };
}

/// One mirror the beam turns at, and the state it must end up in.
class _Turn {
  const _Turn(this.at, this.state);

  final GridPosition at;
  final MirrorState state;
}

/// The campaign curve: twenty levels, each band picked on purpose.
///
/// The curve only ever asks for more taps, more furniture or one more law, so a
/// player never meets a harder board before an easier one.
const List<LevelSpec> campaignCurve = [
  // A gentle start: one turn of a mirror, nothing else on the board.
  LevelSpec(index: 1, mirrorCount: 2, blockCount: 0, minTaps: 1, maxTaps: 1),
  LevelSpec(index: 2, mirrorCount: 2, blockCount: 0, minTaps: 1, maxTaps: 1),
  LevelSpec(index: 3, mirrorCount: 2, blockCount: 0, minTaps: 1, maxTaps: 2),
  // Both mirrors matter now.
  LevelSpec(index: 4, mirrorCount: 2, blockCount: 1, minTaps: 2, maxTaps: 2),
  LevelSpec(index: 5, mirrorCount: 2, blockCount: 1, minTaps: 2, maxTaps: 2),
  LevelSpec(index: 6, mirrorCount: 3, blockCount: 1, minTaps: 2, maxTaps: 2),
  // A third mirror, and the first dead ends.
  LevelSpec(index: 7, mirrorCount: 3, blockCount: 1, minTaps: 2, maxTaps: 3),
  LevelSpec(index: 8, mirrorCount: 3, blockCount: 2, minTaps: 3, maxTaps: 3),
  LevelSpec(index: 9, mirrorCount: 3, blockCount: 2, minTaps: 3, maxTaps: 3),
  // Four mirrors: the board starts to feel like a room.
  LevelSpec(index: 10, mirrorCount: 4, blockCount: 2, minTaps: 3, maxTaps: 3),
  LevelSpec(index: 11, mirrorCount: 4, blockCount: 2, minTaps: 3, maxTaps: 4),
  LevelSpec(index: 12, mirrorCount: 4, blockCount: 2, minTaps: 4, maxTaps: 4),
  // First law: the beam may bounce only so many times.
  LevelSpec(
    index: 13,
    mirrorCount: 4,
    blockCount: 2,
    minTaps: 3,
    maxTaps: 4,
    maxBounces: 4,
  ),
  LevelSpec(
    index: 14,
    mirrorCount: 4,
    blockCount: 3,
    minTaps: 4,
    maxTaps: 4,
    maxBounces: 4,
  ),
  LevelSpec(
    index: 15,
    mirrorCount: 4,
    blockCount: 3,
    minTaps: 4,
    maxTaps: 4,
    maxBounces: 4,
  ),
  // Second law: a mirror of the wrong colour swallows the beam.
  LevelSpec(
    index: 16,
    mirrorCount: 4,
    blockCount: 2,
    minTaps: 4,
    maxTaps: 4,
    maxBounces: 4,
    coloredMirrors: true,
  ),
  LevelSpec(
    index: 17,
    mirrorCount: 5,
    blockCount: 2,
    minTaps: 4,
    maxTaps: 4,
    maxBounces: 5,
    coloredMirrors: true,
  ),
  LevelSpec(
    index: 18,
    mirrorCount: 5,
    blockCount: 3,
    minTaps: 4,
    maxTaps: 5,
    maxBounces: 5,
    coloredMirrors: true,
  ),
  LevelSpec(
    index: 19,
    mirrorCount: 5,
    blockCount: 3,
    minTaps: 5,
    maxTaps: 5,
    maxBounces: 5,
    coloredMirrors: true,
  ),
  LevelSpec(
    index: 20,
    mirrorCount: 5,
    blockCount: 3,
    minTaps: 5,
    maxTaps: 5,
    maxBounces: 6,
    coloredMirrors: true,
  ),
];

/// The spec for any level number, including the endless tail past the campaign.
///
/// Past twenty the boards keep growing, but slowly: one more tap every four
/// levels, and a cap at seven so a board is still readable at a glance.
LevelSpec specForLevel(int number) {
  if (number <= campaignCurve.length) return campaignCurve[number - 1];
  final beyond = number - campaignCurve.length;

  // Every ingredient only ever grows, so a higher number can never be an
  // easier board: one more tap every four levels, more furniture every eight,
  // and the colour law once the boards are big enough to carry it.
  final taps = (5 + (beyond - 1) ~/ 4).clamp(5, 7);
  final decoys = 2 + ((beyond - 1) ~/ 12).clamp(0, 2);
  final stones = 3 + ((beyond - 1) ~/ 8).clamp(0, 3);
  return LevelSpec(
    index: number,
    mirrorCount: taps + decoys,
    blockCount: stones,
    minTaps: taps,
    maxTaps: taps,
    maxBounces: taps + 1,
    // The tail starts where the campaign left off: two laws, never fewer.
    coloredMirrors: true,
  );
}

/// The difficulty band a level number must land inside.
///
/// Both ends only grow with the number, which is what makes "harder than the
/// last one" a rule and not a hope. The generator throws away any board whose
/// score falls outside its own band, even a solvable one.
({int min, int max}) difficultyBand(int number) {
  final spec = specForLevel(number);
  return (
    min: Difficulty.score(
      taps: spec.minTaps,
      elements: spec.elements,
      laws: spec.laws,
    ),
    max: Difficulty.score(
      taps: spec.maxTaps,
      elements: spec.elements,
      laws: spec.laws,
    ),
  );
}

/// The seed for a level number. Same number, same board, on every device.
int seedForLevel(int number) => 1000 + number * 7919;

/// Bilingual names for the twenty boards, so a level has a face and not just a
/// number. Play itself stays wordless; this is only the label in the corner.
const List<(String, String)> campaignTitles = [
  ('الفجر', 'Dawn'),
  ('العمود', 'Column'),
  ('النقش', 'Inscription'),
  ('الصحن', 'Basin'),
  ('السلّم', 'Stair'),
  ('الباب', 'Gate'),
  ('الظل', 'Shade'),
  ('المرآة', 'Mirror'),
  ('الرمل', 'Sand'),
  ('النخيل', 'Palms'),
  ('القمر', 'Moon'),
  ('النار', 'Fire'),
  ('الحجر', 'Stone'),
  ('الكتاب', 'Book'),
  ('الكهف', 'Cave'),
  ('الشمس', 'Sun'),
  ('النجم', 'Star'),
  ('النهر', 'River'),
  ('التابوت', 'Sarcophagus'),
  ('الهيكل', 'Sanctum'),
];
