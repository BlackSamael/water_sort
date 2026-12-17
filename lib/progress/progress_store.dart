import 'package:shared_preferences/shared_preferences.dart';

import '../game/level_catalog.dart';

/// Saved progress: the highest level unlocked, and which levels are solved.
///
/// Same storage as the build plan: shared_preferences, no database.
class ProgressStore {
  ProgressStore._(this._prefs, this._unlocked, this._completed);

  /// Keep this in step with the level count in your generator.
  static const int levelCount = LevelCatalog.count;

  static const String _unlockedKey = 'ws_unlocked_level';
  static const String _completedKey = 'ws_completed_levels';

  /// The key the earlier build wrote the furthest level to. Read once so
  /// progress made before this screen existed is not lost.
  static const String _legacyFurthestKey = 'ws_furthest_level';
  static const String _olderFurthestKey = 'furthestLevel';

  final SharedPreferences _prefs;
  int _unlocked;
  final Set<int> _completed;

  static Future<ProgressStore> load() async {
    final prefs = await SharedPreferences.getInstance();

    final legacy = prefs.getInt(_legacyFurthestKey) ??
        prefs.getInt(_olderFurthestKey) ??
        1;
    final raw = prefs.getInt(_unlockedKey) ?? legacy;
    final unlocked = raw < 1 ? 1 : (raw > levelCount ? levelCount : raw);

    final completed = <int>{};
    for (final value in prefs.getStringList(_completedKey) ?? const <String>[]) {
      final level = int.tryParse(value);
      if (level != null && level >= 1 && level <= levelCount) {
        completed.add(level);
      }
    }

    return ProgressStore._(prefs, unlocked, completed);
  }

  /// Highest level the player may open.
  int get unlockedLevel => _unlocked;

  /// Where Play starts: the highest level unlocked.
  int get continueLevel => _unlocked;

  int get completedCount => _completed.length;

  bool isUnlocked(int level) => level >= 1 && level <= _unlocked;

  bool isCompleted(int level) => _completed.contains(level);

  /// Call this the moment a level is solved, before any win dialog.
  Future<void> markCompleted(int level) async {
    if (level < 1 || level > levelCount) return;
    _completed.add(level);
    final nextLevel = level < levelCount ? level + 1 : levelCount;
    if (nextLevel > _unlocked) {
      _unlocked = nextLevel;
    }
    await _prefs.setInt(_unlockedKey, _unlocked);
    await _prefs.setInt(_legacyFurthestKey, _unlocked);
    final asText = _completed.map((level) => level.toString()).toList()..sort();
    await _prefs.setStringList(_completedKey, asText);
  }

  /// Used by the settings sheet if you want a start-over control.
  Future<void> reset() async {
    _completed.clear();
    _unlocked = 1;
    await _prefs.setInt(_unlockedKey, 1);
    await _prefs.setInt(_legacyFurthestKey, 1);
    await _prefs.remove(_completedKey);
  }
}
