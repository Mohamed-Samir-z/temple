import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../core/models/level_data.dart';

/// Loads the puzzle boards that ship inside the app.
///
/// Levels live as JSON in assets/levels so they can be edited without touching
/// code, and so the same files feed the tests.
class LevelRepository {
  const LevelRepository({List<String>? assetPaths}) : _assetPaths = assetPaths;

  final List<String>? _assetPaths;

  List<String> get assetPaths => _assetPaths ?? defaultAssetPaths;

  /// The campaign, in order. Every one of these files was written by
  /// tool/generate_levels.dart after passing the validator.
  static const int campaignLength = 20;

  static List<String> get defaultAssetPaths => [
        for (var i = 1; i <= campaignLength; i++)
          'assets/levels/gen/${i.toString().padLeft(2, '0')}.json',
      ];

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
