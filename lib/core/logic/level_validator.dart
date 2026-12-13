import '../models/cell_type.dart';
import '../models/level_data.dart';
import '../models/mirror_state.dart';
import 'light_solver.dart';

/// The result of checking one level end to end.
class LevelValidation {
  const LevelValidation({
    required this.levelId,
    required this.solvable,
    required this.shortestSolution,
    required this.solutionCount,
    required this.checkedSettings,
    required this.problems,
    required this.minimumTaps,
  });

  final String levelId;
  final bool solvable;

  /// The fewest taps that light the target, or null when there is no answer.
  final List<MirrorState>? shortestSolution;

  /// How many distinct mirror settings light the target.
  final int solutionCount;

  /// How many settings were tried.
  final int checkedSettings;

  final List<String> problems;

  /// The fewest taps that light the target. Not the number of mirrors: only
  /// the mirrors that have to change count.
  final int minimumTaps;

  bool get isValid => solvable && problems.isEmpty;

  @override
  String toString() => 'LevelValidation($levelId, solvable: $solvable, '
      'taps: $minimumTaps, solutions: $solutionCount, problems: $problems)';
}

/// Proves a puzzle can be solved before it ships.
///
/// It tries every combination of the turnable mirrors and only asks that at
/// least one answer exists. It never demands a unique solution: several routes
/// to the target is a feature, not a bug.
class LevelValidator {
  const LevelValidator(this.level, {this.maxCombinations = 4096});

  final LevelData level;
  final int maxCombinations;

  LevelValidation validate() {
    final problems = <String>[];

    if (level.targets.length != 1) {
      problems.add('expected exactly one target, found ${level.targets.length}');
    }
    if (level.doors.length != 1) {
      problems.add('expected exactly one gate, found ${level.doors.length}');
    }
    if (!level.contains(level.source)) {
      problems.add('the emitter sits outside the board');
    } else if (level.cellAt(level.source).type != CellType.wall) {
      problems.add('the emitter must sit on a wall cell');
    }
    if (!level.contains(level.beamStart)) {
      problems.add('the beam would start outside the board');
    }

    final mirrorCount = level.rotatables.length;
    final combinations = 1 << mirrorCount;
    if (combinations > maxCombinations) {
      problems.add('too many turnable mirrors to check: $mirrorCount');
      return LevelValidation(
        levelId: level.id,
        solvable: false,
        shortestSolution: null,
        solutionCount: 0,
        checkedSettings: 0,
        problems: problems,
        minimumTaps: -1,
      );
    }

    final initial = level.initialMirrors;
    final solutions = <List<MirrorState>>[];
    final solver = LightSolver(level);
    var checked = 0;

    for (var mask = 0; mask < combinations; mask++) {
      final settings = <MirrorState>[];
      for (var i = 0; i < mirrorCount; i++) {
        final flipped = (mask >> i) & 1 == 1;
        settings.add(flipped ? initial[i].toggled : initial[i]);
      }
      checked++;
      if (solver.solve(settings).targetLit) {
        solutions.add(settings);
      }
    }

    solutions.sort((a, b) => _taps(initial, a).compareTo(_taps(initial, b)));
    if (solutions.isEmpty) {
      problems.add('no mirror setting lights the target');
    }

    return LevelValidation(
      levelId: level.id,
      solvable: solutions.isNotEmpty,
      shortestSolution: solutions.isEmpty ? null : solutions.first,
      solutionCount: solutions.length,
      checkedSettings: checked,
      problems: problems,
      minimumTaps: solutions.isEmpty ? -1 : _taps(initial, solutions.first),
    );
  }

  static int _taps(List<MirrorState> from, List<MirrorState> to) {
    var taps = 0;
    for (var i = 0; i < from.length; i++) {
      if (from[i] != to[i]) taps++;
    }
    return taps;
  }
}
