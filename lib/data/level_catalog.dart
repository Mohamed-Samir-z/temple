import 'dart:convert';

import '../core/logic/level_generator.dart';
import '../core/models/level_data.dart';
import 'level_repository.dart';

/// Every level the game can open, and where each one comes from.
///
/// The first twenty are files that were generated and checked offline, so the
/// opening hours of the game are hand-picked. Past twenty the board is built
/// from the level number alone, which means two phones on opposite sides of the
/// world meet exactly the same puzzle at level 47, and the campaign never runs
/// out of rooms.
///
/// A generated board is only handed back after [LevelValidator] has proved it
/// can be solved, and the proof is cached with it, so the check runs once.
class LevelCatalog {
  LevelCatalog({
    LevelRepository repository = const LevelRepository(),
    Map<String, String> cache = const {},
    this.persistCache,
  })  : _repository = repository,
        _cache = Map<String, String>.of(cache);

  static const int campaignLength = 20;

  final LevelRepository _repository;

  /// Generated boards already proved solvable, keyed by level id.
  final Map<String, String> _cache;

  /// Called after a new board is added to the cache, so it survives a restart.
  final Future<void> Function(Map<String, String> cache)? persistCache;

  final List<LevelData> _campaign = [];
  final Map<int, LevelData> _built = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    _campaign
      ..clear()
      ..addAll(await _repository.load());
    _loaded = true;
  }

  /// The level at a zero-based index, building it if it has to.
  LevelData levelAt(int index) {
    final cached = _built[index];
    if (cached != null) return cached;

    final number = index + 1;
    final level = _build(number);
    _built[index] = level;
    return level;
  }

  LevelData _build(int number) {
    if (number <= _campaign.length) {
      return _campaign[number - 1];
    }

    final id = idAt(number - 1);
    final stored = _cache[id];
    if (stored != null) {
      return LevelRepository.parse(stored);
    }

    final spec = specForLevel(number);
    final titles = titleAt(number - 1);
    final generated = const LevelGenerator(maxAttempts: 4000).generate(
      spec,
      seed: seedForLevel(number),
      id: id,
      titleAr: titles.$1,
      titleEn: titles.$2,
    );

    // The generator only returns boards that already passed the validator, so
    // this fallback should never be needed; it keeps a bug from freezing the
    // game on a blank board.
    if (generated == null) {
      return _campaign.isEmpty
          ? LevelRepository.parse(_fallbackJson)
          : _campaign.last;
    }

    final json = jsonEncode(generated.json);
    _cache[id] = json;
    persistCache?.call(_cache);
    return generated.level;
  }

  /// The id a level will have, without building the board.
  String idAt(int index) {
    final number = index + 1;
    if (number <= _campaign.length) return _campaign[number - 1].id;
    return 'gen-$number';
  }

  (String, String) titleAt(int index) {
    final number = index + 1;
    if (number <= _campaign.length) {
      final level = _campaign[number - 1];
      return (level.titleAr, level.titleEn);
    }
    // Past the campaign the boards are rooms, not names: the number is the name.
    return ('المرحلة $number', 'Level $number');
  }

  String titleArAt(int index) => titleAt(index).$1;

  String titleEnAt(int index) => titleAt(index).$2;

  static const String _fallbackJson = '''
{"id":"fallback","titleAr":"الفجر","titleEn":"Dawn","par":1,
 "source":{"row":4,"col":0},"sourceDirection":"east",
 "rules":{"maxBounces":8},
 "grid":["....o...","........","........","........","@...\\\\...","........","........","....D..."]}
''';
}
