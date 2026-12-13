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
  });

  final int saveVersion;

  /// How many levels are open, counted from the first.
  final int unlockedLevels;

  final Set<String> completedLevels;
  final Map<String, int> levelStars;
  final bool soundEnabled;

  SaveData copyWith({
    int? saveVersion,
    int? unlockedLevels,
    Set<String>? completedLevels,
    Map<String, int>? levelStars,
    bool? soundEnabled,
  }) {
    return SaveData(
      saveVersion: saveVersion ?? this.saveVersion,
      unlockedLevels: unlockedLevels ?? this.unlockedLevels,
      completedLevels: completedLevels ?? this.completedLevels,
      levelStars: levelStars ?? this.levelStars,
      soundEnabled: soundEnabled ?? this.soundEnabled,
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

  static const String keyVersion = 'save_version';
  static const String keyUnlocked = 'unlocked_levels';
  static const String keyCompleted = 'completed_levels';
  static const String keyStars = 'level_stars';
  static const String keySound = 'sound_enabled';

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
    return SaveData(
      saveVersion: version,
      unlockedLevels: prefs.getInt(keyUnlocked) ?? 1,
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
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyVersion);
    await prefs.remove(keyUnlocked);
    await prefs.remove(keyCompleted);
    await prefs.remove(keyStars);
    await prefs.remove(keySound);
  }
}
