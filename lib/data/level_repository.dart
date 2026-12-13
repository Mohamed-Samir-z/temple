import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../core/models/level_data.dart';

/// Loads the puzzle boards that ship inside the app.
///
/// Levels live as JSON in assets/levels so they can be edited without touching
/// code, and so the same files feed the tests.
class LevelRepository {
  const LevelRepository({this.assetPaths = defaultAssetPaths});

  static const List<String> defaultAssetPaths = [
    'assets/levels/01_first_light.json',
    'assets/levels/02_stone.json',
    'assets/levels/03_two_mirrors.json',
  ];

  final List<String> assetPaths;

  Future<List<LevelData>> load() async {
    final levels = <LevelData>[];
    for (final path in assetPaths) {
      final raw = await rootBundle.loadString(path);
      levels.add(parse(raw));
    }
    return List<LevelData>.unmodifiable(levels);
  }

  /// Pure parsing, so tests can feed JSON straight from disk.
  Future<LevelData> loadOne(String assetPath) async =>
      parse(await rootBundle.loadString(assetPath));

  static LevelData parse(String rawJson) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    return LevelData.fromJson(map);
  }
}
