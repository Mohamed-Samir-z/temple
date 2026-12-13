import 'package:flutter/foundation.dart';

import '../core/logic/light_solver.dart';
import '../core/models/cell_type.dart';
import '../core/models/grid_position.dart';
import '../core/models/level_data.dart';
import '../core/models/mirror_state.dart';
import '../data/save_repository.dart';

/// Owns the puzzle: which level is open, where every mirror points, and the
/// light those mirrors produce.
///
/// The beam is solved once per tap, never per frame. ChangeNotifier only, so
/// the screen can rebuild with a ListenableBuilder and nothing else.
class GameController extends ChangeNotifier {
  GameController({
    required List<LevelData> levels,
    required SaveRepository saveRepository,
    SaveData save = const SaveData(),
    int startLevel = 0,
  })  : // ignore: prefer_initializing_formals
        _levels = List<LevelData>.unmodifiable(levels),
        _saveRepository = saveRepository,
        _save = save {
    _openLevel(startLevel.clamp(0, _levels.length - 1));
  }

  final List<LevelData> _levels;
  final SaveRepository _saveRepository;

  SaveData _save;
  int _levelIndex = 0;

  /// The board as it is right now. Movable stones change it, so it is not
  /// always the pristine level from the list.
  late LevelData _board;
  late List<MirrorState> _mirrors;
  late LightSolution _solution;
  int _moves = 0;
  int _lastTurnIndex = -1;
  List<MirrorState> _mirrorsBeforeTurn = const [];
  int _solveCount = 0;

  List<LevelData> get levels => _levels;
  int get levelIndex => _levelIndex;
  LevelData get level => _board;
  List<MirrorState> get mirrors => List<MirrorState>.unmodifiable(_mirrors);
  LightSolution get solution => _solution;
  int get moves => _moves;
  bool get solved => _solution.targetLit;
  int get lastTurnIndex => _lastTurnIndex;
  List<MirrorState> get mirrorsBeforeTurn => _mirrorsBeforeTurn;
  int get solveCount => _solveCount;
  SaveData get save => _save;
  bool get soundEnabled => _save.soundEnabled;
  int get unlockedLevels => _save.unlockedLevels;

  int get stars {
    if (!solved) return 0;
    if (_moves <= level.par) return 3;
    if (_moves <= level.par + 2) return 2;
    return 1;
  }

  bool isUnlocked(int index) => index < _save.unlockedLevels;

  int starsFor(int index) => _save.starsFor(_levels[index].id);

  /// Stars for any level id, including today's daily puzzle.
  int starsForId(String levelId) => _save.starsFor(levelId);

  /// The stone the beam is resting on, if the law allows sliding it.
  GridPosition? get litStone {
    if (!level.rules.movableBlocks) return null;
    final blocked = _solution.blockedAt;
    if (blocked == null) return null;
    if (_board.cellAt(blocked).type != CellType.movableBlock) return null;
    return blocked;
  }

  /// A tap either turns a mirror, slides a lit stone, or does nothing.
  /// Single tap, no dragging.
  void tap(GridPosition cell) {
    if (solved) return;
    if (_board.cellAt(cell).type == CellType.movableBlock) {
      _slideStone(cell);
      return;
    }
    final index = level.rotatableIndex(cell);
    if (index < 0) return;

    _mirrorsBeforeTurn = List<MirrorState>.of(_mirrors);
    _mirrors[index] = _mirrors[index].toggled;
    _lastTurnIndex = index;
    _moves++;
    _solution = LightSolver(level).solve(_mirrors);

    if (solved) {
      _solveCount++;
      _recordWin();
    }
    notifyListeners();
  }

  void reset() {
    _openLevel(_levelIndex);
    notifyListeners();
  }

  void nextLevel() {
    if (_levelIndex + 1 >= _levels.length) return;
    _openLevel(_levelIndex + 1);
    notifyListeners();
  }

  void goToLevel(int index) {
    if (index < 0 || index >= _levels.length) return;
    if (!isUnlocked(index)) return;
    _openLevel(index);
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _save = _save.copyWith(soundEnabled: enabled);
    notifyListeners();
    await _saveRepository.save(_save);
  }

  /// A stone slides one cell along its groove, and only while the light is on
  /// it. The law is what makes the light a tool rather than just a goal.
  void _slideStone(GridPosition cell) {
    if (!level.rules.movableBlocks) return;
    if (litStone != cell) return;
    final rail = _board.cellAt(cell).rail;
    final target = switch (rail) {
      1 => GridPosition(cell.row, cell.col + 1),
      2 => GridPosition(cell.row + 1, cell.col),
      _ => cell,
    };
    if (target == cell) return;
    if (!_board.contains(target)) return;
    if (_board.cellAt(target).type != CellType.floor) return;

    _board = _board.movedStone(cell, target);
    _lastTurnIndex = -1;
    _moves++;
    _solution = LightSolver(_board).solve(_mirrors);
    if (solved) {
      _solveCount++;
      _recordWin();
    }
    notifyListeners();
  }

  void _openLevel(int index) {
    _levelIndex = index;
    _board = _levels[index];
    _mirrors = List<MirrorState>.of(level.initialMirrors);
    _solution = LightSolver(level).solve(_mirrors);
    _moves = 0;
    _lastTurnIndex = -1;
    _mirrorsBeforeTurn = List<MirrorState>.of(_mirrors);
  }

  void _recordWin() {
    final id = level.id;
    final completed = {..._save.completedLevels, id};
    final stars = {..._save.levelStars};
    if (stars[id] == null || stars[id]! < this.stars) {
      stars[id] = this.stars;
    }
    final unlocked = _save.unlockedLevels < _levelIndex + 2
        ? _levelIndex + 2
        : _save.unlockedLevels;
    _save = _save.copyWith(
      completedLevels: completed,
      levelStars: stars,
      unlockedLevels: unlocked.clamp(1, _levels.length),
    );
    // Fire and forget: a save failure must never break the puzzle.
    _saveRepository.save(_save);
  }
}
