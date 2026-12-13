import '../core/models/level_data.dart';
import 'level_catalog.dart';

/// Where the controller gets its boards from.
///
/// A daily puzzle is a fixed list of one. The campaign is a window that keeps
/// growing. The controller never needs to know which one it holds.
abstract class LevelSource {
  int get length;

  LevelData levelAt(int index);

  /// The stable id of a level, without building the board.
  String idAt(int index);

  /// The number the player sees. A random level keeps its own number even
  /// though it is the only board in its list.
  int numberAt(int index);

  String titleArAt(int index);

  String titleEnAt(int index);
}

/// A list that never changes: the daily puzzle, and the tests.
class FixedLevels implements LevelSource {
  const FixedLevels(this.levels, {this.startNumber = 1});

  final List<LevelData> levels;

  /// The number the first board carries. The daily puzzle and a random level
  /// both run alone, and both keep the number they came from.
  final int startNumber;

  @override
  int numberAt(int index) => startNumber + index;

  @override
  int get length => levels.length;

  @override
  LevelData levelAt(int index) => levels[index];

  @override
  String idAt(int index) => levels[index].id;

  @override
  String titleArAt(int index) => levels[index].titleAr;

  @override
  String titleEnAt(int index) => levels[index].titleEn;
}

/// The endless campaign: always [openCount] boards on the table.
///
/// The last completed level plus ten, so a player always has a stretch of new
/// puzzles in front of them without ever being shown a wall of locked doors.
class CampaignLevels implements LevelSource {
  CampaignLevels(this.catalog, this._openCount);

  final LevelCatalog catalog;
  int _openCount;

  int get openCount => _openCount;

  set openCount(int value) => _openCount = value < 1 ? 1 : value;

  @override
  int get length => _openCount;

  @override
  int numberAt(int index) => index + 1;

  @override
  LevelData levelAt(int index) => catalog.levelAt(index);

  @override
  String idAt(int index) => catalog.idAt(index);

  @override
  String titleArAt(int index) => catalog.titleArAt(index);

  @override
  String titleEnAt(int index) => catalog.titleEnAt(index);
}
