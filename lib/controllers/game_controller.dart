import 'package:flutter/foundation.dart';

import '../core/logic/light_solver.dart';
import '../core/models/cell_type.dart';
import '../core/models/grid_position.dart';
import '../core/models/level_data.dart';
import '../core/models/mirror_state.dart';
import '../data/level_catalog.dart';
import '../data/level_source.dart';
import '../data/save_repository.dart';

/// Owns the puzzle: which level is open, where every mirror points, and the
/// light those mirrors produce.
///
/// The beam is solved once per tap, never per frame. ChangeNotifier only, so
/// the screen can rebuild with a ListenableBuilder and nothing else.
class GameController extends ChangeNotifier {
  GameController({
    required LevelSource levels,
    required SaveRepository saveRepository,
    SaveData save = const SaveData(),
    int startLevel = 0,
    this.recordsProgress = true,
  })  : _source = levels,
        _saveRepository = saveRepository,
        _save = save {
    _openLevel(startLevel.clamp(0, _source.length - 1));
  }

  /// The endless campaign: a catalog of boards and a window of ten open doors
  /// ahead of the last win.
  factory GameController.campaign({
    required LevelCatalog catalog,
    required SaveRepository saveRepository,
    SaveData save = const SaveData(),
    int startLevel = 0,
  }) {
    return GameController(
      levels: CampaignLevels(catalog, save.openLevels),
      saveRepository: saveRepository,
      save: save,
      startLevel: startLevel,
    );
  }

  final LevelSource _source;
  final SaveRepository _saveRepository;

  /// False for the daily puzzle and for a random level: they are side rooms,
  /// so winning one must not move the campaign window.
  final bool recordsProgress;

  SaveData _save;
  int _levelIndex = 0;

  /// The board as it is right now. Movable stones change it, so it is not
  /// always the pristine level from the source.
  late LevelData _board;
  late List<MirrorState> _mirrors;
  late LightSolution _solution;
  int _moves = 0;
  int _lastTurnIndex = -1;
  List<MirrorState> _mirrorsBeforeTurn = const [];
  int _solveCount = 0;

  LevelSource get source => _source;

  /// How many levels are open right now.
  int get levelCount => _source.length;

  int get levelIndex => _levelIndex;

  /// The number the player sees: one-based, and it never stops growing.
  int get levelNumber => _source.numberAt(_levelIndex);

  /// A generated board by number, for the random-level door.
  LevelData? levelByNumber(int number) {
    final source = _source;
    if (source is CampaignLevels && number > 0) {
      return source.catalog.levelAt(number - 1);
    }
    return null;
  }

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

  /// Levels open right now, always ten past the furthest win.
  int get unlockedLevels => _source.length;

  int get highestCompleted => _save.highestCompleted;

  bool get hasNext => _levelIndex + 1 < _source.length;

  int get stars {
    if (!solved) return 0;
    if (_moves <= level.par) return 3;
    if (_moves <= level.par + 2) return 2;
    return 1;
  }

  bool isUnlocked(int index) => index >= 0 && index < _source.length;

  int starsFor(int index) => _save.starsFor(_source.idAt(index));

  /// Stars for any level id, including today's daily puzzle.
  int starsForId(String levelId) => _save.starsFor(levelId);

  String titleArAt(int index) => _source.titleArAt(index);

  String titleEnAt(int index) => _source.titleEnAt(index);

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
    final next = _levelIndex + 1;
    if (next >= _source.length) return;
    _openLevel(next);
    notifyListeners();
  }

  void goToLevel(int index) {
    if (index < 0 || index >= _source.length) return;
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
    _board = _source.levelAt(index);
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

    final number = levelNumber;
    final highest = recordsProgress && number > _save.highestCompleted
        ? number
        : _save.highestCompleted;

    // Winning pushes the window forward: three levels ahead of the last one.
    final source = _source;
    if (source is CampaignLevels) {
      source.openCount = highest + SaveRepository.levelsAhead;
    }

    _save = _save.copyWith(
      completedLevels: completed,
      levelStars: stars,
      highestCompleted: highest,
      unlockedLevels: source.length,
    );
    // Fire and forget: a save failure must never break the puzzle.
    _saveRepository.save(_save);
  }
}
