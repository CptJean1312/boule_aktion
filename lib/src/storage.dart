part of '../main.dart';

/// =====================
/// STORAGE (SharedPreferences, JSON)
/// =====================
class LocalStore {
  static const _playersKey = "players_v1";
  static const _matchesKey = "matches_v1";
  static const _seasonsKey = "seasons_v1";
  static const _currentSeasonIdKey = "current_season_id_v1";
  static const _settingsKey = "settings_v1";
  static const _matchesSeasonPrefix = "matches_season_";

  static Future<List<Player>> loadPlayers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_playersKey);
    if (raw == null) return [];
    final List data = jsonDecode(raw);
    return data.map((e) => Player.fromJson(e)).toList();
  }

  static Future<void> savePlayers(List<Player> players) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(players.map((p) => p.toJson()).toList());
    await prefs.setString(_playersKey, raw);
  }

  static Future<List<Season>> loadSeasons() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_seasonsKey);
    if (raw == null) return [];
    final List data = jsonDecode(raw);
    return data.map((e) => Season.fromJson(e)).toList();
  }

  static Future<void> saveSeasons(List<Season> seasons) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(seasons.map((s) => s.toJson()).toList());
    await prefs.setString(_seasonsKey, raw);
  }

  static Future<String?> loadCurrentSeasonId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currentSeasonIdKey);
  }

  static Future<void> saveCurrentSeasonId(String seasonId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentSeasonIdKey, seasonId);
  }

  static Future<AppSettingsData> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null) return const AppSettingsData.defaults();
    return AppSettingsData.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  static Future<void> saveSettings(AppSettingsData settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  static Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_playersKey);
    await prefs.remove(_matchesKey);
    await prefs.remove(_seasonsKey);
    await prefs.remove(_currentSeasonIdKey);
    await prefs.remove(_settingsKey);
    await clearLegacySeasonMatches();
  }

  static Future<List<MatchRecord>> loadMatches() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_matchesKey);
    if (raw == null) return [];
    final List data = jsonDecode(raw);
    return data.map((e) => MatchRecord.fromJson(e)).toList();
  }

  static Future<void> saveMatches(List<MatchRecord> matches) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(matches.map((m) => m.toJson()).toList());
    await prefs.setString(_matchesKey, raw);
  }

  static Future<List<MatchRecord>> loadLegacySeasonMatches() async {
    final prefs = await SharedPreferences.getInstance();
    final merged = <String, MatchRecord>{};

    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_matchesSeasonPrefix)) continue;
      final raw = prefs.getString(key);
      if (raw == null) continue;
      final List data = jsonDecode(raw);
      for (final item in data) {
        final match = MatchRecord.fromJson(item);
        merged[match.id] = match;
      }
    }

    final matches = merged.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return matches;
  }

  static Future<void> clearLegacySeasonMatches() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_matchesSeasonPrefix)) continue;
      await prefs.remove(key);
    }
  }
}
