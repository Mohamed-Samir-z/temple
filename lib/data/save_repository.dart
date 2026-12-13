import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Everything the game remembers between launches.
class SaveData {
  const SaveData({
    this.saveVersion = SaveRepository.currentVersion,
    this.unlockedLevels = 1,
    this.completedLevels = const <String>{},
    this.levelStars = const <String, int>{},
    this.soundEnabled = true,
    this.highestCompleted = 0,
    this.levelCache = const <String, String>{},
  });

  final int saveVersion;

  /// How many levels are open, counted from the first.
  final int unlockedLevels;

  final Set<String> completedLevels;
  final Map<String, int> levelStars;
  final bool soundEnabled;

  /// The number of the furthest level ever finished. The campaign always keeps
  /// ten levels open ahead of it.
  final int highestCompleted;

  /// Generated boards that were proved solvable, kept so the check runs once
  /// and the same board comes back after a restart.
  final Map<String, String> levelCache;

  /// The open window: three doors past the last win.
  int get openLevels =>
      highestCompleted + SaveRepository.levelsAhead;

  SaveData copyWith({
    int? saveVersion,
    int? unlockedLevels,
    Set<String>? completedLevels,
    Map<String, int>? levelStars,
    bool? soundEnabled,
    int? highestCompleted,
    Map<String, String>? levelCache,
  }) {
    return SaveData(
      saveVersion: saveVersion ?? this.saveVersion,
      unlockedLevels: unlockedLevels ?? this.unlockedLevels,
      completedLevels: completedLevels ?? this.completedLevels,
      levelStars: levelStars ?? this.levelStars,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      highestCompleted: highestCompleted ?? this.highestCompleted,
      levelCache: levelCache ?? this.levelCache,
    );
  }

  int starsFor(String levelId) => levelStars[levelId] ?? 0;

  bool isCompleted(String levelId) => completedLevels.contains(levelId);

  int get totalStars => levelStars.values.fold(0, (sum, s) => sum + s);
}

/// Local-only save: no account, no network.
class SaveRepository {
  const SaveRepository();

  static const int currentVersion = 1;

  /// How many levels stay open ahead of the last one finished.
  ///
  /// Three, not ten: a wide window lets a player skip ahead into a board they
  /// are not ready for, hit a wall, and put the game down. Three keeps the
  /// difficulty curve honest.
  static const int levelsAhead = 3;

  static const String keyVersion = 'save_version';
  static const String keyUnlocked = 'unlocked_levels';
  static const String keyCompleted = 'completed_levels';
  static const String keyStars = 'level_stars';
  static const String keySound = 'sound_enabled';
  static const String keyHighest = 'highest_completed';
  static const String keyLevelCache = 'level_cache';

  Future<SaveData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final version = prefs.getInt(keyVersion) ?? currentVersion;
    if (version > currentVersion) {
      // A newer build wrote this file; keep it untouched and start clean.
      return const SaveData();
    }
    final completed = prefs.getStringList(keyCompleted) ?? const <String>[];
    final starsRaw = prefs.getString(keyStars);
    final stars = <String, int>{};
    if (starsRaw != null && starsRaw.isNotEmpty) {
      final decoded = jsonDecode(starsRaw) as Map<String, dynamic>;
      decoded.forEach((key, value) => stars[key] = (value as num).toInt());
    }
    final cacheRaw = prefs.getString(keyLevelCache);
    final cache = <String, String>{};
    if (cacheRaw != null && cacheRaw.isNotEmpty) {
      (jsonDecode(cacheRaw) as Map<String, dynamic>)
          .forEach((key, value) => cache[key] = value as String);
    }
    final unlocked = prefs.getInt(keyUnlocked) ?? 1;
    // Older saves only knew "how many levels are open", which was one past the
    // last win. Convert that into the furthest level finished.
    final highest = prefs.getInt(keyHighest) ?? (unlocked > 1 ? unlocked - 1 : 0);
    return SaveData(
      saveVersion: version,
      highestCompleted: highest,
      levelCache: cache,
      unlockedLevels: highest + levelsAhead,
      completedLevels: completed.toSet(),
      levelStars: stars,
      soundEnabled: prefs.getBool(keySound) ?? true,
    );
  }

  Future<void> save(SaveData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(keyVersion, currentVersion);
    await prefs.setInt(keyUnlocked, data.unlockedLevels);
    await prefs.setStringList(keyCompleted, data.completedLevels.toList());
    await prefs.setString(keyStars, jsonEncode(data.levelStars));
    await prefs.setBool(keySound, data.soundEnabled);
    await prefs.setInt(keyHighest, data.highestCompleted);
    await prefs.setString(keyLevelCache, jsonEncode(data.levelCache));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyVersion);
    await prefs.remove(keyUnlocked);
    await prefs.remove(keyCompleted);
    await prefs.remove(keyStars);
    await prefs.remove(keySound);
    await prefs.remove(keyHighest);
    await prefs.remove(keyLevelCache);
  }
}
