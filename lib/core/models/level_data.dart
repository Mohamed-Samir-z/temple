import 'cell_type.dart';
import 'direction.dart';
import 'grid_position.dart';
import 'mirror_state.dart';
import 'puzzle_rules.dart';

/// One puzzle board, loaded from assets/levels/*.json.
///
/// The board is a plain grid of [Cell]s. It knows nothing about drawing,
/// animation or Flutter.
class LevelData {
  LevelData({
    required this.id,
    required this.titleAr,
    required this.titleEn,
    required this.par,
    required this.source,
    required this.sourceDirection,
    required this.rules,
    required List<List<Cell>> grid,
  })  : grid = List<List<Cell>>.unmodifiable(
          grid.map((row) => List<Cell>.unmodifiable(row)),
        ),
        rotatables =
            List<GridPosition>.unmodifiable(_find(grid, (c) => c.rotatable)),
        targets = List<GridPosition>.unmodifiable(
            _find(grid, (c) => c.type == CellType.target)),
        doors = List<GridPosition>.unmodifiable(
            _find(grid, (c) => c.type == CellType.door));

  /// Builds a level from ASCII rows. Used by the JSON loader and by tests.
  ///
  ///   .  floor     #  wall      b  block     o  target    D  gate
  ///   /  turnable '/'           \  turnable '\'
  ///   (  fixed '/'              )  fixed '\'   @  the sun emitter
  factory LevelData.fromRows({
    required String id,
    required String titleAr,
    required String titleEn,
    required List<String> rows,
    required GridPosition source,
    required Direction sourceDirection,
    int par = 1,
    PuzzleRules rules = const PuzzleRules(),
    Map<String, int> tints = const {},
  }) {
    if (rows.isEmpty) {
      throw ArgumentError('level $id has no rows');
    }
    final width = rows.first.length;
    for (final row in rows) {
      if (row.length != width) {
        throw ArgumentError('level $id has a ragged row: "$row"');
      }
    }

    final grid = <List<Cell>>[];
    for (var y = 0; y < rows.length; y++) {
      final row = rows[y];
      final cells = <Cell>[];
      for (var x = 0; x < row.length; x++) {
        final ch = row[x];
        final type = CellType.fromChar(ch);
        if (type == null) {
          throw ArgumentError('level $id has an unknown cell "$ch"');
        }
        if (type == CellType.mirror) {
          final state = MirrorState.tryParse(ch) ?? MirrorState.slash;
          final rotatable = ch == '/' || ch == r'\';
          cells.add(Cell(
            CellType.mirror,
            mirror: state,
            rotatable: rotatable,
            tint: tints['$y,$x'] ?? Tint.plain,
          ));
        } else if (type == CellType.movableBlock) {
          cells.add(Cell(type, rail: ch == 'm' ? 1 : 2));
        } else {
          cells.add(Cell(type));
        }
      }
      grid.add(cells);
    }

    return LevelData(
      id: id,
      titleAr: titleAr,
      titleEn: titleEn,
      par: par,
      source: source,
      sourceDirection: sourceDirection,
      rules: rules,
      grid: grid,
    );
  }

  factory LevelData.fromJson(Map<String, dynamic> json) {
    final rows = (json['grid'] as List<dynamic>).cast<String>();
    final sourceJson = json['source'] as Map<String, dynamic>;
    return LevelData.fromRows(
      id: json['id'] as String,
      titleAr: json['titleAr'] as String? ?? '',
      titleEn: json['titleEn'] as String? ?? '',
      par: (json['par'] as num?)?.toInt() ?? 1,
      rows: rows,
      source: GridPosition(
        (sourceJson['row'] as num).toInt(),
        (sourceJson['col'] as num).toInt(),
      ),
      sourceDirection:
          Direction.tryParse(json['sourceDirection'] as String?) ?? Direction.east,
      rules: PuzzleRules.fromJson(json['rules'] as Map<String, dynamic>?),
      tints: {
        for (final entry
            in ((json['tints'] as Map<String, dynamic>?) ?? const {}).entries)
          entry.key: Tint.parse(entry.value as String?) ?? Tint.plain,
      },
    );
  }

  final String id;
  final String titleAr;
  final String titleEn;
  final int par;
  final GridPosition source;
  final Direction sourceDirection;
  final PuzzleRules rules;
  final List<List<Cell>> grid;

  /// Turnable mirrors, in reading order. Their index is their identity in the
  /// solver's orientation list.
  final List<GridPosition> rotatables;
  final List<GridPosition> targets;
  final List<GridPosition> doors;

  int get rowCount => grid.length;
  int get colCount => grid.first.length;

  bool contains(GridPosition p) =>
      p.row >= 0 && p.col >= 0 && p.row < rowCount && p.col < colCount;

  Cell cellAt(GridPosition p) => grid[p.row][p.col];

  int rotatableIndex(GridPosition p) => rotatables.indexOf(p);

  List<MirrorState> get initialMirrors =>
      [for (final p in rotatables) cellAt(p).mirror];

  /// A copy of this board with one stone slid to another cell.
  LevelData movedStone(GridPosition from, GridPosition to) {
    final next = [for (final row in grid) List<Cell>.of(row)];
    next[to.row][to.col] = next[from.row][from.col];
    next[from.row][from.col] = const Cell.floor();
    return LevelData(
      id: id,
      titleAr: titleAr,
      titleEn: titleEn,
      par: par,
      source: source,
      sourceDirection: sourceDirection,
      rules: rules,
      grid: next,
    );
  }

  /// Every movable stone on the board right now.
  List<GridPosition> get movableStones => [
        for (var r = 0; r < rowCount; r++)
          for (var c = 0; c < colCount; c++)
            if (grid[r][c].type == CellType.movableBlock) GridPosition(r, c),
      ];

  /// The cell the beam starts in: one step out of the emitter.
  GridPosition get beamStart => GridPosition(
        source.row + sourceDirection.dy,
        source.col + sourceDirection.dx,
      );

  static List<GridPosition> _find(
    List<List<Cell>> grid,
    bool Function(Cell) test,
  ) {
    final out = <GridPosition>[];
    for (var r = 0; r < grid.length; r++) {
      for (var c = 0; c < grid[r].length; c++) {
        if (test(grid[r][c])) out.add(GridPosition(r, c));
      }
    }
    return out;
  }
}
