
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const BouleAktionApp());
}

/// =====================
/// THEME (schwarz/rot/weiß, atzig)
/// =====================
class BouleAktionApp extends StatelessWidget {
  const BouleAktionApp({super.key});

  @override
  Widget build(BuildContext context) {
    const black = Color(0xFF0B0B0B);
    const red = Color(0xFFE10600);
    const white = Color(0xFFF5F5F5);

    final theme = ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: black,
      colorScheme: const ColorScheme.dark(
        primary: red,
        secondary: red,
        surface: Color(0xFF121212),
        onPrimary: white,
        onSurface: white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: black,
        foregroundColor: white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF121212),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 0,
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontWeight: FontWeight.w800),
        titleLarge: TextStyle(fontWeight: FontWeight.w800),
      ),
      useMaterial3: true,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Antifaschistische Boule Aktion',
      theme: theme,
      home: const BootScreen(),
    );
  }
}

/// =====================
/// MODELS
/// =====================
class Player {
  final String id;
  final String name;

  Player({required this.id, required this.name});

  Map<String, dynamic> toJson() => {"id": id, "name": name};

  static Player fromJson(Map<String, dynamic> j) =>
      Player(id: j["id"], name: j["name"]);
}

class Season {
  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime? closedAt;
  final List<String> participantIds;

  Season({
    required this.id,
    required this.name,
    required this.createdAt,
    this.closedAt,
    required this.participantIds,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "createdAt": createdAt.toIso8601String(),
        "closedAt": closedAt?.toIso8601String(),
        "participantIds": participantIds,
      };

  static Season fromJson(Map<String, dynamic> j) => Season(
        id: j["id"],
        name: j["name"],
        createdAt: DateTime.parse(j["createdAt"]),
        closedAt: j["closedAt"] == null ? null : DateTime.parse(j["closedAt"]),
        participantIds: ((j["participantIds"] ?? []) as List<dynamic>)
            .map((e) => e.toString())
            .toList(),
      );
}

Season _buildOverallSeason({String name = "Gesamt"}) {
  final now = DateTime.now();
  return Season(
    id: "season_${now.millisecondsSinceEpoch}",
    name: name,
    createdAt: now,
    participantIds: const [],
  );
}

bool _isOverallSeason(Season season) {
  return season.participantIds.isEmpty;
}

enum DrinkType { none, pastis, bier }

String drinkLabel(DrinkType t) {
  switch (t) {
    case DrinkType.pastis:
      return "Pastis";
    case DrinkType.bier:
      return "Bier";
    case DrinkType.none:
      return "Nix";
  }
}

IconData drinkIcon(DrinkType t) {
  switch (t) {
    case DrinkType.pastis:
      return Icons.local_bar_rounded;
    case DrinkType.bier:
      return Icons.sports_bar_rounded;
    case DrinkType.none:
      return Icons.block_rounded;
  }
}

class MatchRecord {
  final String id;
  final DateTime date;
  final String playerAId;
  final String playerBId;
  final int scoreA;
  final int scoreB;
  final String winnerId; // player id
  final Map<String, DrinkType> drinks; // playerId -> drink
  final List<String> rallies; // log of scoring actions (e.g. "A +2 -> 5:3")

  MatchRecord({
    required this.id,
    required this.date,
    required this.playerAId,
    required this.playerBId,
    required this.scoreA,
    required this.scoreB,
    required this.winnerId,
    required this.drinks,
    required this.rallies,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "date": date.toIso8601String(),
        "playerAId": playerAId,
        "playerBId": playerBId,
        "scoreA": scoreA,
        "scoreB": scoreB,
        "winnerId": winnerId,
        "drinks": drinks.map((k, v) => MapEntry(k, v.name)),
        "rallies": rallies,
      };

  static MatchRecord fromJson(Map<String, dynamic> j) {
    final Map<String, dynamic> dj = (j["drinks"] ?? {}) as Map<String, dynamic>;
    final drinks = dj.map((k, v) => MapEntry(k, DrinkType.values.byName(v)));
    final List<dynamic> rj = (j["rallies"] ?? []) as List<dynamic>;
    final rallies = rj.map((e) => e.toString()).toList();

    return MatchRecord(
      id: j["id"],
      date: DateTime.parse(j["date"]),
      playerAId: j["playerAId"],
      playerBId: j["playerBId"],
      scoreA: j["scoreA"],
      scoreB: j["scoreB"],
      winnerId: j["winnerId"],
      drinks: drinks,
      rallies: rallies,
    );
  }
}

class AppSettingsData {
  final int targetScore;
  final bool drinksEnabled;
  final bool confirmDialogsEnabled;

  const AppSettingsData({
    required this.targetScore,
    required this.drinksEnabled,
    required this.confirmDialogsEnabled,
  });

  const AppSettingsData.defaults()
      : targetScore = 13,
        drinksEnabled = true,
        confirmDialogsEnabled = true;

  AppSettingsData copyWith({
    int? targetScore,
    bool? drinksEnabled,
    bool? confirmDialogsEnabled,
  }) {
    return AppSettingsData(
      targetScore: targetScore ?? this.targetScore,
      drinksEnabled: drinksEnabled ?? this.drinksEnabled,
      confirmDialogsEnabled:
          confirmDialogsEnabled ?? this.confirmDialogsEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        "targetScore": targetScore,
        "drinksEnabled": drinksEnabled,
        "confirmDialogsEnabled": confirmDialogsEnabled,
      };

  static AppSettingsData fromJson(Map<String, dynamic> j) {
    final rawTargetScore = j["targetScore"];
    final parsedTargetScore = rawTargetScore is int
        ? rawTargetScore
        : int.tryParse(rawTargetScore?.toString() ?? "");

    return AppSettingsData(
      targetScore: (parsedTargetScore ?? 13).clamp(1, 99),
      drinksEnabled: j["drinksEnabled"] != false,
      confirmDialogsEnabled: j["confirmDialogsEnabled"] != false,
    );
  }
}

class AppBackupData {
  final List<Player> players;
  final List<MatchRecord> matches;
  final List<Season> seasons;
  final String currentSeasonId;
  final AppSettingsData settings;

  AppBackupData({
    required this.players,
    required this.matches,
    required this.seasons,
    required this.currentSeasonId,
    required this.settings,
  });

  Map<String, dynamic> toJson() => {
        "version": 1,
        "players": players.map((player) => player.toJson()).toList(),
        "matches": matches.map((match) => match.toJson()).toList(),
        "seasons": seasons.map((season) => season.toJson()).toList(),
        "currentSeasonId": currentSeasonId,
        "settings": settings.toJson(),
      };

  static AppBackupData fromJson(Map<String, dynamic> j) {
    final players = ((j["players"] ?? []) as List<dynamic>)
        .map((entry) => Player.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
    final matches = ((j["matches"] ?? []) as List<dynamic>)
        .map((entry) => MatchRecord.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
    final seasons = ((j["seasons"] ?? []) as List<dynamic>)
        .map((entry) => Season.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
    final settingsJson = j["settings"];

    return AppBackupData(
      players: players,
      matches: matches,
      seasons: seasons,
      currentSeasonId: j["currentSeasonId"]?.toString() ?? "",
      settings: settingsJson is Map
          ? AppSettingsData.fromJson(Map<String, dynamic>.from(settingsJson))
          : const AppSettingsData.defaults(),
    );
  }
}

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

/// =====================
/// BOOT (lädt Daten einmal)
/// =====================
class BootScreen extends StatefulWidget {
  const BootScreen({super.key});

  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen> {
  late Future<_AppState> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  List<MatchRecord> _mergeMatches(
    List<MatchRecord> base,
    List<MatchRecord> incoming,
  ) {
    final byId = <String, MatchRecord>{};
    for (final match in [...base, ...incoming]) {
      byId[match.id] = match;
    }
    final merged = byId.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return merged;
  }

  Future<_AppState> _load() async {
    final players = await LocalStore.loadPlayers();
    var seasons = await LocalStore.loadSeasons();
    final settings = await LocalStore.loadSettings();

    if (seasons.isEmpty) {
      final defaultSeason = _buildOverallSeason();
      seasons = [defaultSeason];
      await LocalStore.saveSeasons(seasons);
    }

    var matches = await LocalStore.loadMatches();
    final legacySeasonMatches = await LocalStore.loadLegacySeasonMatches();
    if (legacySeasonMatches.isNotEmpty) {
      matches = _mergeMatches(matches, legacySeasonMatches);
      await LocalStore.saveMatches(matches);
      await LocalStore.clearLegacySeasonMatches();
    }

    var currentSeasonId = await LocalStore.loadCurrentSeasonId();
    final hasCurrentSeason = currentSeasonId != null &&
        seasons.any((season) => season.id == currentSeasonId);
    if (!hasCurrentSeason) {
      currentSeasonId = seasons.first.id;
      await LocalStore.saveCurrentSeasonId(currentSeasonId);
    }

    return _AppState(
      players: players,
      matches: matches,
      seasons: seasons,
      currentSeasonId: currentSeasonId,
      settings: settings,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AppState>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return _AppShell(state: snap.data!);
      },
    );
  }
}

class _AppState {
  List<Player> players;
  List<MatchRecord> matches;
  List<Season> seasons;
  String currentSeasonId;
  AppSettingsData settings;

  _AppState({
    required this.players,
    required this.matches,
    required this.seasons,
    required this.currentSeasonId,
    required this.settings,
  });
}

List<MatchRecord> _sortedMatches(List<MatchRecord> matches) {
  final sorted = [...matches];
  sorted.sort((a, b) => b.date.compareTo(a.date));
  return sorted;
}

List<MatchRecord> _dedupeMatches(List<MatchRecord> matches) {
  final byId = <String, MatchRecord>{};
  for (final match in matches) {
    byId[match.id] = match;
  }
  return _sortedMatches(byId.values.toList());
}

enum _HistoryDateRange { all, week, month, year }

String _historyDateRangeLabel(_HistoryDateRange range) {
  switch (range) {
    case _HistoryDateRange.all:
      return "Alles";
    case _HistoryDateRange.week:
      return "7 Tage";
    case _HistoryDateRange.month:
      return "30 Tage";
    case _HistoryDateRange.year:
      return "Dieses Jahr";
  }
}

String _initialsFromName(String name) {
  final parts = name
      .trim()
      .split(RegExp(r"\s+"))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return "?";
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

List<Season> _normalizeSeasons(
  List<Season> seasons,
  Set<String> validPlayerIds,
) {
  Season? overallSeason;
  final rebuilt = <Season>[];

  for (final season in seasons) {
    if (_isOverallSeason(season)) {
      overallSeason ??= Season(
        id: season.id,
        name: season.name,
        createdAt: season.createdAt,
        closedAt: null,
        participantIds: const [],
      );
      continue;
    }

    final participantIds = <String>{};
    for (final playerId in season.participantIds) {
      if (validPlayerIds.contains(playerId)) {
        participantIds.add(playerId);
      }
    }
    if (participantIds.length < 2) continue;

    rebuilt.add(
      Season(
        id: season.id,
        name: season.name,
        createdAt: season.createdAt,
        closedAt: season.closedAt,
        participantIds: participantIds.toList(),
      ),
    );
  }

  overallSeason ??= _buildOverallSeason();
  rebuilt.insert(0, overallSeason);
  return _sortedSeasons(rebuilt);
}

bool _seasonIncludesPlayer(Season season, String playerId) {
  return season.participantIds.isEmpty || season.participantIds.contains(playerId);
}

List<Player> _playersForSeason(List<Player> players, Season season) {
  if (season.participantIds.isEmpty) return players;
  return players.where((player) => _seasonIncludesPlayer(season, player.id)).toList();
}

List<MatchRecord> _matchesForSeason(List<MatchRecord> matches, Season season) {
  if (season.participantIds.isEmpty) return matches;
  return matches
      .where(
        (match) =>
            _seasonIncludesPlayer(season, match.playerAId) &&
            _seasonIncludesPlayer(season, match.playerBId),
      )
      .toList();
}

List<Season> _sortedSeasons(List<Season> seasons) {
  final sorted = [...seasons];
  sorted.sort((a, b) {
    if (_isOverallSeason(a) && !_isOverallSeason(b)) return -1;
    if (!_isOverallSeason(a) && _isOverallSeason(b)) return 1;

    final aArchived = a.closedAt != null;
    final bArchived = b.closedAt != null;
    if (aArchived != bArchived) {
      return aArchived ? 1 : -1;
    }

    return b.createdAt.compareTo(a.createdAt);
  });
  return sorted;
}

List<Player> _sortedPlayers(List<Player> players) {
  final sorted = [...players];
  sorted.sort(
    (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
  );
  return sorted;
}

Player _playerOrUnknown(List<Player> players, String playerId) {
  return players.firstWhere(
    (player) => player.id == playerId,
    orElse: () => Player(id: playerId, name: "Unbekannt"),
  );
}

List<Season> _rebuildSeasonsAfterPlayerChange(
  List<Season> seasons, {
  Map<String, String> replacements = const {},
  Set<String> removedIds = const {},
}) {
  final rebuilt = <Season>[];

  for (final season in seasons) {
    if (_isOverallSeason(season)) {
      rebuilt.add(season);
      continue;
    }

    final participantIds = <String>{};
    for (final participantId in season.participantIds) {
      final nextId = replacements[participantId] ?? participantId;
      if (removedIds.contains(nextId)) continue;
      participantIds.add(nextId);
    }

    if (participantIds.length < 2) continue;

    rebuilt.add(
      Season(
        id: season.id,
        name: season.name,
        createdAt: season.createdAt,
        closedAt: season.closedAt,
        participantIds: participantIds.toList(),
      ),
    );
  }

  if (!rebuilt.any(_isOverallSeason)) {
    rebuilt.insert(0, _buildOverallSeason());
  }

  return _sortedSeasons(rebuilt);
}

/// =====================
/// APP SHELL (Tabs)
/// =====================
class _AppShell extends StatefulWidget {
  final _AppState state;
  const _AppShell({required this.state});

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  int index = 0;

  Future<void> _persist() async {
    await LocalStore.savePlayers(widget.state.players);
    await LocalStore.saveMatches(widget.state.matches);
    await LocalStore.saveSeasons(widget.state.seasons);
    await LocalStore.saveCurrentSeasonId(widget.state.currentSeasonId);
    await LocalStore.saveSettings(widget.state.settings);
  }

  Season get _currentSeason {
    return widget.state.seasons.firstWhere(
      (season) => season.id == widget.state.currentSeasonId,
      orElse: () => widget.state.seasons.first,
    );
  }

  Season _fallbackSeason(List<Season> seasons) {
    return seasons.firstWhere(
      _isOverallSeason,
      orElse: () => seasons.first,
    );
  }

  Future<bool> _confirmSeasonAction({
    required String title,
    required String content,
    required String confirmLabel,
    bool forceDialog = false,
  }) async {
    if (!forceDialog && !widget.state.settings.confirmDialogsEnabled) {
      return true;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text("Abbrechen"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _openSeasonSwitcher() async {
    final selectedSeasonId = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            Text(
              "Saison wechseln",
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            ..._sortedSeasons(widget.state.seasons).map((season) {
              final isActive = season.id == widget.state.currentSeasonId;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  isActive ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: Text(season.name),
                subtitle: Text(
                  _isOverallSeason(season)
                      ? "Alle lokal gespeicherten Spiele"
                      : "${season.participantIds.length} ausgewählte Spieler:innen${season.closedAt != null ? " • archiviert" : ""}",
                ),
                onTap: () => Navigator.of(ctx).pop(season.id),
              );
            }),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(ctx).pop("__manage__"),
              icon: const Icon(Icons.tune_rounded),
              label: const Text("Saisons verwalten"),
            ),
          ],
        ),
      ),
    );

    if (!mounted || selectedSeasonId == null) return;
    if (selectedSeasonId == "__manage__") {
      await _openSeasonsManagement();
      return;
    }
    await _switchSeason(selectedSeasonId);
  }

  Future<void> _updateSettings(AppSettingsData nextSettings) async {
    setState(() {
      widget.state.settings = nextSettings;
    });
    await _persist();
  }

  String _buildExportJson() {
    final backup = AppBackupData(
      players: widget.state.players,
      matches: widget.state.matches,
      seasons: widget.state.seasons,
      currentSeasonId: widget.state.currentSeasonId,
      settings: widget.state.settings,
    );
    return const JsonEncoder.withIndent("  ").convert(backup.toJson());
  }

  Future<void> _importBackupJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException("Die JSON-Struktur ist ungültig.");
    }

    final backup = AppBackupData.fromJson(Map<String, dynamic>.from(decoded));
    final players = _sortedPlayers(backup.players);
    final validPlayerIds = players.map((player) => player.id).toSet();
    final matches = _dedupeMatches(backup.matches);
    final seasons = _normalizeSeasons(backup.seasons, validPlayerIds);
    final currentSeasonId = seasons.any(
      (season) => season.id == backup.currentSeasonId,
    )
        ? backup.currentSeasonId
        : seasons.first.id;

    setState(() {
      widget.state.players = players;
      widget.state.matches = matches;
      widget.state.seasons = seasons;
      widget.state.currentSeasonId = currentSeasonId;
      widget.state.settings = backup.settings;
      index = 0;
    });
    await _persist();
  }

  Future<void> _deleteMatch(MatchRecord match) async {
    final a = _playerOrUnknown(widget.state.players, match.playerAId);
    final b = _playerOrUnknown(widget.state.players, match.playerBId);
    final ok = await _confirmSeasonAction(
      title: "Spiel löschen?",
      content:
          "\"${a.name} vs ${b.name}\" vom ${_fmtDate(match.date)} wird aus der lokalen Historie entfernt.",
      confirmLabel: "Löschen",
    );
    if (!ok || !mounted) return;

    setState(() {
      widget.state.matches.removeWhere((entry) => entry.id == match.id);
    });
    await _persist();
  }

  Future<void> _resetAllLocalData() async {
    final firstConfirm = await _confirmSeasonAction(
      title: "Danger Zone: Alles plattmachen?",
      content:
          "Damit fliegen alle lokal gespeicherten Spieler:innen, Spiele, Saisons und Einstellungen raus. Übrig bleibt nur eine frische Gesamt-Saison.",
      confirmLabel: "Weiter",
      forceDialog: true,
    );
    if (!firstConfirm || !mounted) return;

    final secondConfirm = await _confirmSeasonAction(
      title: "Wirklich alles?",
      content:
          "Das ist kein kleiner Frühjahrsputz, das ist digitale Enteignung deines eigenen Archivs. Wenn du weitermachst, ist die lokale Historie weg.",
      confirmLabel: "Ja, wirklich",
      forceDialog: true,
    );
    if (!secondConfirm || !mounted) return;

    final thirdConfirm = await _confirmSeasonAction(
      title: "Letzte Nachfrage aus dem Wurfkollektiv",
      content:
          "Kein Markt, keine Gnade: Nach diesem Klick sind die lokalen Daten Geschichte. Falls du noch zögerst, zieh lieber erst ein Backup.",
      confirmLabel: "Alles zurücksetzen",
      forceDialog: true,
    );
    if (!thirdConfirm || !mounted) return;

    final freshOverallSeason = _buildOverallSeason();
    setState(() {
      widget.state.players = [];
      widget.state.matches = [];
      widget.state.seasons = [freshOverallSeason];
      widget.state.currentSeasonId = freshOverallSeason.id;
      widget.state.settings = const AppSettingsData.defaults();
      index = 0;
    });

    await LocalStore.clearAllData();
    await _persist();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Lokale Daten kollektiv abgeräumt. Frischer Start."),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentSeason = _currentSeason;
    final visiblePlayers = _playersForSeason(widget.state.players, currentSeason);
    final visibleMatches = _matchesForSeason(widget.state.matches, currentSeason);

    final pages = [
      HomeTab(
        seasonName: currentSeason.name,
        players: visiblePlayers,
        matches: visibleMatches,
        onStartMatch: _openNewMatch,
        onOpenMatch: _openMatchDetails,
      ),
      LeaderboardTab(
        title: "Ewige Tabelle: ${currentSeason.name}",
        players: visiblePlayers,
        matches: visibleMatches,
      ),
      HistoryTab(
        title: "Historie",
        players: widget.state.players,
        matches: widget.state.matches,
        seasons: widget.state.seasons,
        initialSeasonId: widget.state.currentSeasonId,
        onOpenMatch: _openMatchDetails,
        onDelete: _deleteMatch,
      ),
      WikiTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Hero(
              tag: "logo",
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  "assets/logo.jpg",
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                "Antifaschistische Boule Aktion",
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _openSeasonSwitcher,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withAlpha(35),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary.withAlpha(80),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          currentSeason.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.expand_more_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: "Einstellungen",
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: pages[index],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: "Home"),
          NavigationDestination(icon: Icon(Icons.emoji_events_rounded), label: "Ewige"),
          NavigationDestination(icon: Icon(Icons.history_rounded), label: "Historie"),
          NavigationDestination(icon: Icon(Icons.menu_book_rounded), label: "Wiki"),
        ],
      ),
      floatingActionButton: index == 0
          ? FloatingActionButton.extended(
              onPressed: _openNewMatch,
              icon: const Icon(Icons.sports_handball_rounded),
              label: const Text("Neues Spiel"),
            )
          : null,
    );
  }

  Future<void> _openNewMatch() async {
    final currentSeason = _currentSeason;
    final result = await Navigator.of(context).push<_NewMatchResult>(
      MaterialPageRoute(
        builder: (_) => NewMatchScreen(
          players: widget.state.players,
          availablePlayerIds: currentSeason.participantIds,
          canAddPlayers: currentSeason.participantIds.isEmpty,
        ),
      ),
    );

    if (result == null) return;

    setState(() {
      widget.state.players = result.players;
    });
    await LocalStore.savePlayers(widget.state.players);

    final playersForMatch = _playersForSeason(widget.state.players, currentSeason);

    if (!mounted) return;
    final matchFinished = await Navigator.of(context).push<MatchRecord>(
      MaterialPageRoute(
        builder: (_) => MatchPlayScreen(
          players: playersForMatch,
          playerAId: result.playerAId,
          playerBId: result.playerBId,
          targetScore: widget.state.settings.targetScore,
          drinksEnabled: widget.state.settings.drinksEnabled,
          confirmBeforeDiscard: widget.state.settings.confirmDialogsEnabled,
        ),
      ),
    );

    if (matchFinished == null) return;

    setState(() {
      widget.state.matches.insert(0, matchFinished);
    });
    await _persist();
  }

  Future<void> _openMatchDetails(MatchRecord match) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MatchDetailScreen(
          match: match,
          players: widget.state.players,
        ),
      ),
    );
  }

  Future<void> _openPlayerDetails(Player player) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PlayerDetailScreen(
          playerId: player.id,
          players: widget.state.players,
          matches: widget.state.matches,
          onOpenMatch: _openMatchDetails,
        ),
      ),
    );
  }

  Future<void> _openPlayersManagement() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PlayersManagementScreen(
          getPlayers: () => widget.state.players,
          getMatches: () => widget.state.matches,
          onOpenPlayer: _openPlayerDetails,
          onCreatePlayer: _createPlayer,
          onEditPlayer: _editPlayer,
          onDeletePlayer: _deletePlayer,
          onMergePlayer: _mergePlayer,
        ),
      ),
    );
  }

  Future<void> _openSeasonsManagement() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SeasonsManagementScreen(
          getPlayers: () => widget.state.players,
          getMatches: () => widget.state.matches,
          getSeasons: () => widget.state.seasons,
          getCurrentSeasonId: () => widget.state.currentSeasonId,
          onCreateSeason: _createSeason,
          onSwitchSeason: _switchSeason,
          onEditSeason: _editSeason,
          onToggleArchiveSeason: _toggleArchiveSeason,
          onDeleteSeason: _deleteSeason,
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AppSettingsScreen(
          initialSettings: widget.state.settings,
          getCurrentSettings: () => widget.state.settings,
          onUpdateSettings: _updateSettings,
          onOpenDataTransfer: () async {
            await Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => DataTransferScreen(
                  exportJson: _buildExportJson(),
                  onImportJson: _importBackupJson,
                ),
                ),
              );
            },
          onResetLocalData: _resetAllLocalData,
          onOpenPlayersManagement: _openPlayersManagement,
          onOpenSeasonsManagement: _openSeasonsManagement,
        ),
      ),
    );
  }

  Future<String?> _showPlayerNameDialog({
    required String title,
    required String confirmLabel,
    String initialName = "",
  }) async {
    final controller = TextEditingController(text: initialName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: "Name",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Abbrechen"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result?.trim();
  }

  Future<void> _createPlayer() async {
    final name = await _showPlayerNameDialog(
      title: "Neue:r Spieler:in",
      confirmLabel: "Anlegen",
    );
    if (name == null || name.isEmpty) return;

    setState(() {
      widget.state.players = _sortedPlayers([
        ...widget.state.players,
        Player(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name,
        ),
      ]);
    });
    await _persist();
  }

  Future<void> _editPlayer(Player player) async {
    final name = await _showPlayerNameDialog(
      title: "Spieler:in bearbeiten",
      confirmLabel: "Speichern",
      initialName: player.name,
    );
    if (name == null || name.isEmpty) return;

    setState(() {
      widget.state.players = _sortedPlayers([
        for (final current in widget.state.players)
          if (current.id == player.id)
            Player(id: current.id, name: name)
          else
            current,
      ]);
    });
    await _persist();
  }

  Future<void> _deletePlayer(Player player) async {
    final removedMatches = widget.state.matches
        .where((match) => match.playerAId == player.id || match.playerBId == player.id)
        .length;
    final affectedSeasons = widget.state.seasons
        .where((season) => season.participantIds.contains(player.id))
        .length;

    final firstConfirm = await _confirmSeasonAction(
      title: "Spieler:in löschen?",
      content:
          "\"${player.name}\" wird aus der App entfernt. Betroffene Saisons werden angepasst.",
      confirmLabel: "Weiter",
    );
    if (!firstConfirm || !mounted) return;

    final secondConfirm = await _confirmSeasonAction(
      title: "Wirklich löschen?",
      content:
          "$removedMatches Spiele und $affectedSeasons Saisons sind betroffen. Spiele mit ${player.name} werden mit gelöscht; Saisons mit weniger als 2 Spieler:innen verschwinden ebenfalls.",
      confirmLabel: "Löschen",
    );
    if (!secondConfirm || !mounted) return;

    setState(() {
      widget.state.players = _sortedPlayers(
        widget.state.players.where((entry) => entry.id != player.id).toList(),
      );
      widget.state.matches = widget.state.matches
          .where((match) => match.playerAId != player.id && match.playerBId != player.id)
          .toList();
      widget.state.seasons = _rebuildSeasonsAfterPlayerChange(
        widget.state.seasons,
        removedIds: {player.id},
      );
      if (!widget.state.seasons
          .any((season) => season.id == widget.state.currentSeasonId)) {
        widget.state.currentSeasonId = _fallbackSeason(widget.state.seasons).id;
      }
    });
    await _persist();
  }

  Future<void> _mergePlayer(Player sourcePlayer) async {
    final mergeTargets = _sortedPlayers(
      widget.state.players.where((player) => player.id != sourcePlayer.id).toList(),
    );
    if (mergeTargets.isEmpty) return;

    String? targetId = mergeTargets.first.id;
    final selectedTargetId = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text("${sourcePlayer.name} zusammenführen"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Wähle die Spieler:in, unter deren Namen alle Daten künftig laufen sollen.",
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: targetId,
                items: mergeTargets
                    .map(
                      (player) => DropdownMenuItem(
                        value: player.id,
                        child: Text(player.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setModalState(() => targetId = value),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("Abbrechen"),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(targetId),
              child: const Text("Weiter"),
            ),
          ],
        ),
      ),
    );

    if (selectedTargetId == null || !mounted) return;
    final targetPlayer = widget.state.players.firstWhere(
      (player) => player.id == selectedTargetId,
    );
    final directDuels = widget.state.matches
        .where(
          (match) =>
              (match.playerAId == sourcePlayer.id && match.playerBId == targetPlayer.id) ||
              (match.playerAId == targetPlayer.id && match.playerBId == sourcePlayer.id),
        )
        .length;

    final confirmMerge = await _confirmSeasonAction(
      title: "Spieler:innen zusammenführen?",
      content:
          "\"${sourcePlayer.name}\" wird in \"${targetPlayer.name}\" überführt. $directDuels direkte Duelle zwischen beiden Namen würden dabei entfernt.",
      confirmLabel: "Zusammenführen",
    );
    if (!confirmMerge || !mounted) return;

    setState(() {
      final rebuiltMatches = <MatchRecord>[];
      for (final match in widget.state.matches) {
        final nextPlayerAId =
            match.playerAId == sourcePlayer.id ? targetPlayer.id : match.playerAId;
        final nextPlayerBId =
            match.playerBId == sourcePlayer.id ? targetPlayer.id : match.playerBId;

        if (nextPlayerAId == nextPlayerBId) {
          continue;
        }

        final nextDrinks = <String, DrinkType>{};
        for (final entry in match.drinks.entries) {
          final nextPlayerId =
              entry.key == sourcePlayer.id ? targetPlayer.id : entry.key;
          final currentDrink = nextDrinks[nextPlayerId];
          if (currentDrink == null || currentDrink == DrinkType.none) {
            nextDrinks[nextPlayerId] = entry.value;
          }
        }

        rebuiltMatches.add(
          MatchRecord(
            id: match.id,
            date: match.date,
            playerAId: nextPlayerAId,
            playerBId: nextPlayerBId,
            scoreA: match.scoreA,
            scoreB: match.scoreB,
            winnerId: match.winnerId == sourcePlayer.id
                ? targetPlayer.id
                : match.winnerId,
            drinks: nextDrinks,
            rallies: List<String>.from(match.rallies),
          ),
        );
      }

      widget.state.players = _sortedPlayers(
        widget.state.players
            .where((player) => player.id != sourcePlayer.id)
            .toList(),
      );
      widget.state.matches = rebuiltMatches;
      widget.state.seasons = _rebuildSeasonsAfterPlayerChange(
        widget.state.seasons,
        replacements: {sourcePlayer.id: targetPlayer.id},
      );
      if (!widget.state.seasons
          .any((season) => season.id == widget.state.currentSeasonId)) {
        widget.state.currentSeasonId = _fallbackSeason(widget.state.seasons).id;
      }
    });
    await _persist();
  }

  Future<void> _createSeason() async {
    final result = await Navigator.of(context).push<Season>(
      MaterialPageRoute(
        builder: (_) => NewSeasonScreen(players: widget.state.players),
      ),
    );

    if (result == null) return;

    setState(() {
      widget.state.seasons.add(result);
      widget.state.currentSeasonId = result.id;
    });
    await _persist();
  }

  Future<void> _switchSeason(String seasonId) async {
    if (seasonId == widget.state.currentSeasonId) return;
    setState(() {
      widget.state.currentSeasonId = seasonId;
    });
    await _persist();
  }

  Future<void> _editSeason(Season season) async {
    final updatedSeason = await Navigator.of(context).push<Season>(
      MaterialPageRoute(
        builder: (_) => NewSeasonScreen(
          players: widget.state.players,
          initialSeason: season,
        ),
      ),
    );

    if (updatedSeason == null) return;

    setState(() {
      final index = widget.state.seasons.indexWhere((s) => s.id == season.id);
      if (index == -1) return;
      widget.state.seasons[index] = updatedSeason;
    });
    await _persist();
  }

  Future<void> _toggleArchiveSeason(Season season) async {
    if (_isOverallSeason(season)) return;

    if (season.closedAt == null) {
      final ok = await _confirmSeasonAction(
        title: "Saison archivieren?",
        content:
            "Die Saison \"${season.name}\" bleibt erhalten, wird aber als archiviert markiert.",
        confirmLabel: "Archivieren",
      );
      if (!ok || !mounted) return;
    }

    setState(() {
      final index = widget.state.seasons.indexWhere((s) => s.id == season.id);
      if (index == -1) return;
      widget.state.seasons[index] = Season(
        id: season.id,
        name: season.name,
        createdAt: season.createdAt,
        closedAt: season.closedAt == null ? DateTime.now() : null,
        participantIds: List<String>.from(season.participantIds),
      );
    });
    await _persist();
  }

  Future<void> _deleteSeason(Season season) async {
    final firstConfirm = await _confirmSeasonAction(
      title: "Saison löschen?",
      content: _isOverallSeason(season)
          ? "Du löschst gerade die Über-Saison \"${season.name}\". Die lokal gespeicherten Spiele bleiben erhalten, aber die Gesamtansicht wird danach frisch neu aufgebaut."
          : "Die Saison \"${season.name}\" wird gelöscht. Die lokal gespeicherten Spiele bleiben erhalten.",
      confirmLabel: "Weiter",
    );
    if (!firstConfirm || !mounted) return;

    final secondConfirm = await _confirmSeasonAction(
      title: "Wirklich wirklich?",
      content: _isOverallSeason(season)
          ? "Das ist der große rote Knopf. Kollektive Datenpflege ist kein Ort für neoliberale Hektik."
          : "Wenn die Saison weg ist, ist die gespeicherte Filtergruppe weg. Die Spiele selbst bleiben.",
      confirmLabel: "Ja, löschen",
    );
    if (!secondConfirm || !mounted) return;

    if (_isOverallSeason(season)) {
      final thirdConfirm = await _confirmSeasonAction(
        title: "Dritte Nachfrage",
        content: "Letzte Warnung aus dem Boule-Politzirkel: Die Erinnerung der Genoss:innen wird nicht leichtfertig privatisiert. Wenn du fortfährst, wird nur die Über-Saison neu aufgesetzt, nicht die Spielehistorie.",
        confirmLabel: "Trotzdem löschen",
      );
      if (!thirdConfirm || !mounted) return;
    }

    setState(() {
      widget.state.seasons.removeWhere((entry) => entry.id == season.id);

      if (_isOverallSeason(season)) {
        widget.state.seasons.insert(0, _buildOverallSeason());
      }

      if (widget.state.seasons.isEmpty) {
        widget.state.seasons = [_buildOverallSeason()];
      }

      if (!widget.state.seasons
          .any((entry) => entry.id == widget.state.currentSeasonId)) {
        widget.state.currentSeasonId = _fallbackSeason(widget.state.seasons).id;
      }
    });
    await _persist();
  }
}

/// =====================
/// HOME TAB
/// =====================
class HomeTab extends StatelessWidget {
  final String seasonName;
  final List<Player> players;
  final List<MatchRecord> matches;
  final VoidCallback onStartMatch;
  final ValueChanged<MatchRecord> onOpenMatch;

  const HomeTab({
    super.key,
    required this.seasonName,
    required this.players,
    required this.matches,
    required this.onStartMatch,
    required this.onOpenMatch,
  });

  @override
  Widget build(BuildContext context) {
    final totalMatches = matches.length;
    final uniquePlayers = players.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Auf Schweine Werfen",
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Text("Saison: $seasonName"),
                      const SizedBox(height: 4),
                      Text("$totalMatches Spiele • $uniquePlayers Spieler:innen"),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: onStartMatch,
                        icon: const Icon(Icons.sports_handball_rounded),
                        label: const Text("Spiel starten"),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Hero(
                  tag: "logo",
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      "assets/logo.jpg",
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Letzte Spiele",
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                if (matches.isEmpty)
                  const _EmptyStateCard(
                    icon: Icons.history_toggle_off_rounded,
                    title: "Noch keine Spiele gespeichert",
                    body:
                        "Die Chronik ist gerade leer. Zeit, das Schweinchen rauszuholen und Geschichte in den Schotter zu schreiben.",
                  )
                else
                  ...matches.take(5).map((m) {
                    final a = _playerOrUnknown(players, m.playerAId);
                    final b = _playerOrUnknown(players, m.playerBId);
                    final winner = (m.winnerId == a.id) ? a.name : b.name;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => onOpenMatch(m),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text("${a.name} vs ${b.name}")),
                                  Text("${m.scoreA}:${m.scoreB}",
                                      style: const TextStyle(fontWeight: FontWeight.w800)),
                                  const SizedBox(width: 10),
                                  Icon(
                                    Icons.emoji_events_rounded,
                                    size: 18,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(winner),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _fmtDate(m.date),
                                style: TextStyle(color: Colors.white.withAlpha(170)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            "Willkommen zur Antifaschistischen Boule-Aktion!",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withAlpha(210)),
          ),
        ),
      ],
    );
  }
}

/// =====================
/// NEW MATCH SCREEN (Spieler wählen / erstellen)
/// =====================
class _NewMatchResult {
  final List<Player> players;
  final String playerAId;
  final String playerBId;

  _NewMatchResult({
    required this.players,
    required this.playerAId,
    required this.playerBId,
  });
}

class _SeasonSummary {
  final Season season;
  final List<Player> players;
  final List<MatchRecord> matches;

  _SeasonSummary({
    required this.season,
    required this.players,
    required this.matches,
  });
}

class NewMatchScreen extends StatefulWidget {
  final List<Player> players;
  final List<String> availablePlayerIds;
  final bool canAddPlayers;

  const NewMatchScreen({
    super.key,
    required this.players,
    required this.availablePlayerIds,
    required this.canAddPlayers,
  });

  @override
  State<NewMatchScreen> createState() => _NewMatchScreenState();
}

class NewSeasonScreen extends StatefulWidget {
  final List<Player> players;
  final Season? initialSeason;

  const NewSeasonScreen({
    super.key,
    required this.players,
    this.initialSeason,
  });

  @override
  State<NewSeasonScreen> createState() => _NewSeasonScreenState();
}

class _NewSeasonScreenState extends State<NewSeasonScreen> {
  final TextEditingController _nameController = TextEditingController();
  final Set<String> _selectedIds = <String>{};

  bool get _isEditing => widget.initialSeason != null;

  bool get _isOverallEdit {
    final season = widget.initialSeason;
    return season != null && _isOverallSeason(season);
  }

  bool get _canSave {
    final name = _nameController.text.trim();
    return name.isNotEmpty && (_isOverallEdit || _selectedIds.length >= 2);
  }

  @override
  void initState() {
    super.initState();
    final initialSeason = widget.initialSeason;
    if (initialSeason != null) {
      _nameController.text = initialSeason.name;
      _selectedIds.addAll(initialSeason.participantIds);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _togglePlayer(String playerId, bool selected) {
    setState(() {
      if (selected) {
        _selectedIds.add(playerId);
      } else {
        _selectedIds.remove(playerId);
      }
    });
  }

  void _save() {
    if (!_canSave) return;
    final now = DateTime.now();
    final season = Season(
      id: widget.initialSeason?.id ?? "season_${now.millisecondsSinceEpoch}",
      name: _nameController.text.trim(),
      createdAt: widget.initialSeason?.createdAt ?? now,
      closedAt: widget.initialSeason?.closedAt,
      participantIds: _isOverallEdit ? const [] : _selectedIds.toList(),
    );
    Navigator.of(context).pop(season);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? "Saison bearbeiten" : "Neue Saison"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Saisonname",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: _isOverallEdit ? "z. B. Gesamt" : "z. B. Erik + Maxi",
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_isOverallEdit)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  "Die Über-Saison zeigt immer alle lokal gespeicherten Spiele an. Hier kannst du nur den Namen ändern.",
                  style: TextStyle(color: Colors.white.withAlpha(190)),
                ),
              ),
            ),
          if (!_isOverallEdit)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Spieler:innen auswählen",
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Wähle mindestens 2 Spieler:innen für diese Saison aus.",
                      style: TextStyle(color: Colors.white.withAlpha(190)),
                    ),
                    const SizedBox(height: 12),
                  if (widget.players.isEmpty)
                      Text(
                        "Noch keine Spieler:innen vorhanden. Lege sie zuerst in den Einstellungen an.",
                        style: TextStyle(color: Colors.white.withAlpha(190)),
                      )
                    else
                      ...widget.players.map(
                        (player) => CheckboxListTile(
                          value: _selectedIds.contains(player.id),
                          onChanged: (selected) =>
                              _togglePlayer(player.id, selected ?? false),
                          title: Text(player.name),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton.icon(
          onPressed: _canSave ? _save : null,
          icon: const Icon(Icons.check_rounded),
          label: Text(_isEditing ? "Saison speichern" : "Saison anlegen"),
        ),
      ),
    );
  }
}

class _NewMatchScreenState extends State<NewMatchScreen> {
  late List<Player> localPlayers;
  String? aId;
  String? bId;

  List<Player> get availablePlayers {
    if (widget.availablePlayerIds.isEmpty) return localPlayers;
    return localPlayers
        .where((player) => widget.availablePlayerIds.contains(player.id))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    localPlayers = [...widget.players];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Neues Spiel"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Spieler:innen wählen",
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _playerPicker(
                    label: "Team A",
                    value: aId,
                    onChanged: (v) => setState(() => aId = v),
                  ),
                  const SizedBox(height: 12),
                  _playerPicker(
                    label: "Team B",
                    value: bId,
                    onChanged: (v) => setState(() => bId = v),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: (aId != null && bId != null && aId != bId)
                              ? () {
                                  Navigator.of(context).pop(
                                    _NewMatchResult(
                                      players: localPlayers,
                                      playerAId: aId!,
                                      playerBId: bId!,
                                    ),
                                  );
                                }
                              : null,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text("Los geht’s"),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (widget.canAddPlayers)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Spieler:innen hinzufügen",
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: _addPlayerDialog,
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text("Neue:r Spieler:in"),
                    ),
                    const SizedBox(height: 10),
                    Text("Aktuell: ${localPlayers.length} Spieler:innen"),
                  ],
                ),
              ),
            ),
          if (!widget.canAddPlayers)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  "Diese Saison hat einen festen Kreis an Spieler:innen. Neue Spieler:innen fügst du gleich in der Saison-Verwaltung hinzu.",
                  style: TextStyle(color: Colors.white.withAlpha(190)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _playerPicker({
    required String label,
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(width: 80, child: Text(label)),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonFormField<String>(
            initialValue: value,
            items: availablePlayers
                .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                .toList(),
            onChanged: onChanged,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _addPlayerDialog() async {
    final controller = TextEditingController();
    final created = await showDialog<Player>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Neue:r Spieler:in"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: "Name",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Abbrechen"),
          ),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              final p = Player(
                id: DateTime.now().microsecondsSinceEpoch.toString(),
                name: name,
              );
              Navigator.of(ctx).pop(p);
            },
            child: const Text("Hinzufügen"),
          ),
        ],
      ),
    );

    if (created == null) return;
    setState(() {
      localPlayers.add(created);
    });
  }
}

/// =====================
/// MATCH PLAY (konfigurierbare Zielpunktzahl, Undo, optional Drinks)
/// =====================
class MatchPlayScreen extends StatefulWidget {
  final List<Player> players;
  final String playerAId;
  final String playerBId;
  final int targetScore;
  final bool drinksEnabled;
  final bool confirmBeforeDiscard;

  const MatchPlayScreen({
    super.key,
    required this.players,
    required this.playerAId,
    required this.playerBId,
    required this.targetScore,
    required this.drinksEnabled,
    required this.confirmBeforeDiscard,
  });

  @override
  State<MatchPlayScreen> createState() => _MatchPlayScreenState();
}

class _MatchPlayScreenState extends State<MatchPlayScreen> {
  late Player a;
  late Player b;

  int scoreA = 0;
  int scoreB = 0;

  final List<List<int>> history = [];
  final List<String> rallyLog = [];

  bool finished = false; // reached target score, but can still correct
  Player? winner;

  @override
  void initState() {
    super.initState();
    a = widget.players.firstWhere((p) => p.id == widget.playerAId);
    b = widget.players.firstWhere((p) => p.id == widget.playerBId);
    _recomputeWinner();
  }

  void _pushUndo() {
    history.add([scoreA, scoreB]);
  }

  String _scoreStr() => "$scoreA:$scoreB";

  String _teamName(String team) => (team == 'A') ? a.name : b.name;

  void _log(String entry) {
    rallyLog.add(entry);
    // keep last 50 to avoid uncontrolled growth
    if (rallyLog.length > 50) {
      rallyLog.removeRange(0, rallyLog.length - 50);
    }
  }

  String? get _lastRally => rallyLog.isEmpty ? null : rallyLog.last;

  void _recomputeWinner() {
    if (scoreA >= widget.targetScore && scoreB < widget.targetScore) {
      finished = true;
      winner = a;
      return;
    }
    if (scoreB >= widget.targetScore && scoreA < widget.targetScore) {
      finished = true;
      winner = b;
      return;
    }
    finished = false;
    winner = null;
  }

  void _undo() {
    if (history.isEmpty) return;
    final last = history.removeLast();
    setState(() {
      scoreA = last[0];
      scoreB = last[1];
      _recomputeWinner();
      _log("Undo → ${_scoreStr()}");
    });
  }

  Future<void> _addPointA() async {
    await _addPoints(team: 'A', delta: 1);
  }

  Future<void> _addPointB() async {
    await _addPoints(team: 'B', delta: 1);
  }

  Future<void> _addPoints({required String team, required int delta}) async {
    if (delta <= 0) return;
    if (scoreA >= widget.targetScore || scoreB >= widget.targetScore) return;

    _pushUndo();
    setState(() {
      if (team == 'A') {
        scoreA = (scoreA + delta).clamp(0, widget.targetScore);
      } else {
        scoreB = (scoreB + delta).clamp(0, widget.targetScore);
      }
      _recomputeWinner();
      _log("${_teamName(team)} +$delta → ${_scoreStr()}");
    });
  }

  void _subPointA() {
    if (scoreA <= 0) return;
    _pushUndo();
    setState(() {
      scoreA--;
      _recomputeWinner();
      _log("${a.name} -1 → ${_scoreStr()}");
    });
  }

  void _subPointB() {
    if (scoreB <= 0) return;
    _pushUndo();
    setState(() {
      scoreB--;
      _recomputeWinner();
      _log("${b.name} -1 → ${_scoreStr()}");
    });
  }

  Future<void> _quickAddMenu(String team) async {
    if (scoreA >= widget.targetScore || scoreB >= widget.targetScore) return;

    final delta = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "${team == 'A' ? a.name : b.name}: Punkte hinzufügen",
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => Navigator.of(ctx).pop(1), child: const Text("+1")),
              const SizedBox(height: 10),
              FilledButton(onPressed: () => Navigator.of(ctx).pop(2), child: const Text("+2")),
              const SizedBox(height: 10),
              FilledButton(onPressed: () => Navigator.of(ctx).pop(3), child: const Text("+3")),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text("Abbrechen")),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return;
    if (delta == null) return;
    await _addPoints(team: team, delta: delta);
  }

  Future<void> _finalizeMatch() async {
    if (!finished || winner == null) return;
    await _finishMatch(winner: winner!);
  }

  Future<void> _finishMatch({required Player winner}) async {
    Map<String, DrinkType>? drinks;
    if (widget.drinksEnabled) {
      drinks = await Navigator.of(context).push<Map<String, DrinkType>>(
        MaterialPageRoute(
          builder: (_) => DrinksPickScreen(a: a, b: b),
        ),
      );
    }

    if (!mounted) return;

    final record = MatchRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: DateTime.now(),
      playerAId: a.id,
      playerBId: b.id,
      scoreA: scoreA,
      scoreB: scoreB,
      winnerId: winner.id,
      drinks: drinks ??
          {
            a.id: DrinkType.none,
            b.id: DrinkType.none,
          },
      rallies: List<String>.from(rallyLog),
    );

    Navigator.of(context).pop(record);
  }

  Future<bool> _confirmExit() async {
    // If nothing happened, allow back without drama
    final changed = (scoreA != 0 || scoreB != 0 || rallyLog.isNotEmpty);
    if (!changed) return true;
    if (!widget.confirmBeforeDiscard) return true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Match abbrechen?"),
        content: const Text(
          "Das Spiel wird nicht gespeichert.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text("Weiterspielen"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text("Abbrechen"),
          ),
        ],
      ),
    );

    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final winnerNow = winner?.name;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final shouldExit = await _confirmExit();
        if (shouldExit) {
          navigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text("${a.name} vs ${b.name}"),
          actions: [
            IconButton(
              tooltip: "Abbrechen",
              onPressed: () async {
                final navigator = Navigator.of(context);
                final shouldExit = await _confirmExit();
                if (shouldExit) {
                  navigator.pop();
                }
              },
              icon: const Icon(Icons.close_rounded),
            ),
            IconButton(
              tooltip: "Undo",
              onPressed: history.isEmpty ? null : _undo,
              icon: const Icon(Icons.undo_rounded),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (winnerNow != null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.emoji_events_rounded,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "${widget.targetScore} erreicht. $winnerNow führt. Du kannst noch korrigieren.",
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.tonal(
                          onPressed: _finalizeMatch,
                          child: Text(
                            widget.drinksEnabled ? "Drinks" : "Speichern",
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_lastRally != null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.notes_rounded,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Letzte Aufnahme: ${_lastRally!}",
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      child: _scoreCard(
                        name: a.name,
                        score: scoreA,
                        onPlus: _addPointA,
                        onPlusLong: () => _quickAddMenu('A'),
                        onMinus: _subPointA,
                        isLeading: scoreA > scoreB,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _scoreCard(
                        name: b.name,
                        score: scoreB,
                        onPlus: _addPointB,
                        onPlusLong: () => _quickAddMenu('B'),
                        onMinus: _subPointB,
                        isLeading: scoreB > scoreA,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Bis ${widget.targetScore} Punkte. Undo rettet Leben.",
                style: TextStyle(color: Colors.white.withAlpha(191)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scoreCard({
    required String name,
    required int score,
    required Future<void> Function() onPlus,
    required Future<void> Function() onPlusLong,
    required VoidCallback onMinus,
    required bool isLeading,
  }) {
    final primary = Theme.of(context).colorScheme.primary;

    return AnimatedScale(
      duration: const Duration(milliseconds: 180),
      scale: isLeading ? 1.02 : 1.0,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              Expanded(
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Text(
                      "$score",
                      key: ValueKey(score),
                      style: TextStyle(
                        fontSize: 72,
                        fontWeight: FontWeight.w900,
                        color: score >= widget.targetScore ? primary : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: onMinus,
                      icon: const Icon(Icons.remove_rounded),
                      label: const Text("-1"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onLongPress: () => onPlusLong(),
                      child: FilledButton.icon(
                        onPressed: onPlus,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text("+1"),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// =====================
/// DRINK PICK (am Match-Ende)
/// =====================
class DrinksPickScreen extends StatefulWidget {
  final Player a;
  final Player b;
  const DrinksPickScreen({super.key, required this.a, required this.b});

  @override
  State<DrinksPickScreen> createState() => _DrinksPickScreenState();
}

class _DrinksPickScreenState extends State<DrinksPickScreen> {
  DrinkType aDrink = DrinkType.none;
  DrinkType bDrink = DrinkType.none;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Drinks eintragen")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Was wurde getrunken?",
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 14),
                  _drinkRow(widget.a.name, aDrink,
                      (v) => setState(() => aDrink = v)),
                  const SizedBox(height: 12),
                  _drinkRow(widget.b.name, bDrink,
                      (v) => setState(() => bDrink = v)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop({
                        widget.a.id: aDrink,
                        widget.b.id: bDrink,
                      });
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text("Speichern"),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _drinkRow(
      String name, DrinkType current, ValueChanged<DrinkType> onChanged) {
    return Row(
      children: [
        Expanded(child: Text(name)),
        const SizedBox(width: 12),
        SegmentedButton<DrinkType>(
          segments: const [
            ButtonSegment(
                value: DrinkType.none,
                label: Text("Nix"),
                icon: Icon(Icons.block_rounded)),
            ButtonSegment(
                value: DrinkType.bier,
                label: Text("Bier"),
                icon: Icon(Icons.sports_bar_rounded)),
            ButtonSegment(
                value: DrinkType.pastis,
                label: Text("Pastis"),
                icon: Icon(Icons.local_bar_rounded)),
          ],
          selected: {current},
          onSelectionChanged: (set) => onChanged(set.first),
        ),
      ],
    );
  }
}

/// =====================
/// LEADERBOARD (ewige Tabelle)
/// =====================
class LeaderboardTab extends StatelessWidget {
  final String title;
  final List<Player> players;
  final List<MatchRecord> matches;

  const LeaderboardTab({
    super.key,
    required this.title,
    required this.players,
    required this.matches,
  });

  @override
  Widget build(BuildContext context) {
    final stats = <String, _Stats>{};
    for (final p in players) {
      stats[p.id] = _Stats(player: p);
    }

    for (final m in matches) {
      final a = stats[m.playerAId];
      final b = stats[m.playerBId];
      if (a == null || b == null) continue;

      a.played++;
      b.played++;

      if (m.winnerId == a.player.id) {
        a.wins++;
        b.losses++;
      } else if (m.winnerId == b.player.id) {
        b.wins++;
        a.losses++;
      }
    }

    final rows = stats.values.toList()
      ..sort((x, y) {
        final winDiff = y.wins.compareTo(x.wins);
        if (winDiff != 0) return winDiff;
        return (y.winRate).compareTo(x.winRate);
      });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const Text("Noch keine Daten.")
                else
                  ...rows.asMap().entries.map((e) {
                    final rank = e.key + 1;
                    final s = e.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text(
                              "$rank",
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              s.player.name,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text("${s.wins}-${s.losses}"),
                          const SizedBox(width: 12),
                          Text("${(s.winRate * 100).toStringAsFixed(0)}%"),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class MatchDetailScreen extends StatelessWidget {
  final MatchRecord match;
  final List<Player> players;

  const MatchDetailScreen({
    super.key,
    required this.match,
    required this.players,
  });

  @override
  Widget build(BuildContext context) {
    final playerA = _playerOrUnknown(players, match.playerAId);
    final playerB = _playerOrUnknown(players, match.playerBId);
    final winner = match.winnerId == playerA.id ? playerA : playerB;
    final drinks = [
      (playerA, match.drinks[playerA.id] ?? DrinkType.none),
      (playerB, match.drinks[playerB.id] ?? DrinkType.none),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text("${playerA.name} vs ${playerB.name}"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Match-Details",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _scoreSummary(
                          context,
                          label: playerA.name,
                          score: match.scoreA,
                          isWinner: winner.id == playerA.id,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _scoreSummary(
                          context,
                          label: playerB.name,
                          score: match.scoreB,
                          isWinner: winner.id == playerB.id,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text("Datum: ${_fmtDate(match.date)}"),
                  const SizedBox(height: 6),
                  Text("Sieger:in: ${winner.name}"),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Drinks",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  ...drinks.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(child: Text(entry.$1.name)),
                          Icon(
                            drinkIcon(entry.$2),
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(drinkLabel(entry.$2)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Rally-Log",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (match.rallies.isEmpty)
                    const Text("Für dieses Spiel wurde kein Log gespeichert.")
                  else
                    ...match.rallies.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text(
                                "${entry.key + 1}",
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(entry.value)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _scoreSummary(
    BuildContext context, {
    required String label,
    required int score,
    required bool isWinner,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isWinner
              ? Theme.of(context).colorScheme.primary.withAlpha(140)
              : Colors.white.withAlpha(20),
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            "$score",
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: isWinner
                  ? Theme.of(context).colorScheme.primary
                  : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class PlayerDetailScreen extends StatelessWidget {
  final String playerId;
  final List<Player> players;
  final List<MatchRecord> matches;
  final ValueChanged<MatchRecord> onOpenMatch;

  const PlayerDetailScreen({
    super.key,
    required this.playerId,
    required this.players,
    required this.matches,
    required this.onOpenMatch,
  });

  @override
  Widget build(BuildContext context) {
    final player = _playerOrUnknown(players, playerId);
    final playerMatches = _sortedMatches(
      matches
          .where(
            (match) => match.playerAId == playerId || match.playerBId == playerId,
          )
          .toList(),
    );

    final headToHeads = <String, _HeadToHeadStats>{};
    final drinks = _PlayerDrinkStats();
    var wins = 0;

    for (final match in playerMatches) {
      final opponentId = match.playerAId == playerId ? match.playerBId : match.playerAId;
      final opponent = _playerOrUnknown(players, opponentId);
      final stats = headToHeads.putIfAbsent(
        opponentId,
        () => _HeadToHeadStats(opponent: opponent),
      );
      stats.played++;
      if (match.winnerId == playerId) {
        stats.wins++;
        wins++;
      } else {
        stats.losses++;
      }
      if (stats.lastMatchAt == null || match.date.isAfter(stats.lastMatchAt!)) {
        stats.lastMatchAt = match.date;
        stats.lastMatch = match;
      }

      switch (match.drinks[playerId] ?? DrinkType.none) {
        case DrinkType.pastis:
          drinks.pastis++;
          break;
        case DrinkType.bier:
          drinks.bier++;
          break;
        case DrinkType.none:
          drinks.nix++;
          break;
      }
    }

    final losses = playerMatches.length - wins;
    final winRate = playerMatches.isEmpty ? 0.0 : wins / playerMatches.length;
    final directDuels = headToHeads.values.toList()
      ..sort((a, b) {
        final playedDiff = b.played.compareTo(a.played);
        if (playedDiff != 0) return playedDiff;
        return b.wins.compareTo(a.wins);
      });
    final favoriteOpponent = directDuels.isEmpty ? null : directDuels.first;

    return Scaffold(
      appBar: AppBar(
        title: Text(player.name),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor:
                            Theme.of(context).colorScheme.primary.withAlpha(45),
                        child: Text(
                          _initialsFromName(player.name),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              player.name,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Persönliche Lage im Wurfkollektiv.",
                              style: TextStyle(color: Colors.white.withAlpha(190)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _statPill(
                        context,
                        icon: Icons.sports_handball_rounded,
                        label: "Spiele",
                        value: "${playerMatches.length}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.emoji_events_rounded,
                        label: "Siege",
                        value: "$wins",
                      ),
                      _statPill(
                        context,
                        icon: Icons.flag_outlined,
                        label: "Niederlagen",
                        value: "$losses",
                      ),
                      _statPill(
                        context,
                        icon: Icons.percent_rounded,
                        label: "Quote",
                        value: "${(winRate * 100).toStringAsFixed(0)}%",
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (favoriteOpponent != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Lieblingsgegner:in",
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "${favoriteOpponent.opponent.name} war bisher ${favoriteOpponent.played} Mal am Start.",
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Bilanz: ${favoriteOpponent.wins}-${favoriteOpponent.losses}"
                      "${favoriteOpponent.lastMatchAt != null ? " • letztes Duell ${_fmtDate(favoriteOpponent.lastMatchAt!)}" : ""}",
                      style: TextStyle(color: Colors.white.withAlpha(190)),
                    ),
                  ],
                ),
              ),
            ),
          if (favoriteOpponent != null) const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Durstprotokoll",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _statPill(
                        context,
                        icon: Icons.sports_bar_rounded,
                        label: "Bier",
                        value: "${drinks.bier}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.local_bar_rounded,
                        label: "Pastis",
                        value: "${drinks.pastis}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.block_rounded,
                        label: "Nix",
                        value: "${drinks.nix}",
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Direkte Duelle",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (directDuels.isEmpty)
                    const Text(
                      "Noch keine direkten Duelle gespeichert. Gerade herrscht also Frieden auf dem Platz.",
                    )
                  else
                    ...directDuels.map(
                      (duel) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: duel.lastMatch == null
                              ? null
                              : () => onOpenMatch(duel.lastMatch!),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    duel.opponent.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  "${duel.wins}-${duel.losses}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  "${duel.played} Spiele",
                                  style: TextStyle(
                                    color: Colors.white.withAlpha(180),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Letzte Gefechte",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (playerMatches.isEmpty)
                    const Text(
                      "Noch keine Matches im Archiv. Der Klassenkampf auf Schotter wartet.",
                    )
                  else
                    ...playerMatches.take(6).map((match) {
                      final playerA = _playerOrUnknown(players, match.playerAId);
                      final playerB = _playerOrUnknown(players, match.playerBId);
                      final won = match.winnerId == playerId;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => onOpenMatch(match),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("${playerA.name} vs ${playerB.name}"),
                                      const SizedBox(height: 4),
                                      Text(
                                        _fmtDate(match.date),
                                        style: TextStyle(
                                          color: Colors.white.withAlpha(180),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  "${match.scoreA}:${match.scoreB}",
                                  style: const TextStyle(fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(width: 10),
                                Icon(
                                  won
                                      ? Icons.emoji_events_rounded
                                      : Icons.shield_outlined,
                                  color: won
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.white.withAlpha(180),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statPill(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withAlpha(20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            "$label $value",
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _HeadToHeadStats {
  final Player opponent;
  int played = 0;
  int wins = 0;
  int losses = 0;
  DateTime? lastMatchAt;
  MatchRecord? lastMatch;

  _HeadToHeadStats({required this.opponent});
}

class _PlayerDrinkStats {
  int bier = 0;
  int pastis = 0;
  int nix = 0;
}

class _EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              icon,
              size: 36,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withAlpha(190)),
            ),
          ],
        ),
      ),
    );
  }
}

class AppSettingsScreen extends StatefulWidget {
  final AppSettingsData initialSettings;
  final AppSettingsData Function() getCurrentSettings;
  final Future<void> Function(AppSettingsData settings) onUpdateSettings;
  final Future<void> Function() onOpenDataTransfer;
  final Future<void> Function() onResetLocalData;
  final Future<void> Function() onOpenPlayersManagement;
  final Future<void> Function() onOpenSeasonsManagement;

  const AppSettingsScreen({
    super.key,
    required this.initialSettings,
    required this.getCurrentSettings,
    required this.onUpdateSettings,
    required this.onOpenDataTransfer,
    required this.onResetLocalData,
    required this.onOpenPlayersManagement,
    required this.onOpenSeasonsManagement,
  });

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  late AppSettingsData _settings;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
  }

  Future<void> _applySettings(AppSettingsData nextSettings) async {
    setState(() {
      _settings = nextSettings;
      _saving = true;
    });
    await widget.onUpdateSettings(nextSettings);
    if (!mounted) return;
    setState(() {
      _saving = false;
    });
  }

  Future<void> _editTargetScore() async {
    final controller = TextEditingController(
      text: _settings.targetScore.toString(),
    );

    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Zielpunktzahl"),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: "z. B. 13",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Abbrechen"),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value == null || value < 1 || value > 99) return;
              Navigator.of(ctx).pop(value);
            },
            child: const Text("Speichern"),
          ),
        ],
      ),
    );

    if (result == null) return;
    await _applySettings(_settings.copyWith(targetScore: result));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Einstellungen"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Kollektive Verwaltung",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.people_alt_rounded),
                    title: const Text("Spieler:innen verwalten"),
                    subtitle: const Text(
                      "Namen organisieren, Dubletten auflösen und das Wurfkollektiv sortieren.",
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: widget.onOpenPlayersManagement,
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.group_work_rounded),
                    title: const Text("Saisons verwalten"),
                    subtitle: const Text(
                      "Bündnisse anlegen, umbenennen, archivieren oder bei Bedarf wieder einstampfen.",
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: widget.onOpenSeasonsManagement,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Regeln des Wurfbetriebs",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.flag_rounded),
                    title: const Text("Zielpunktzahl"),
                    subtitle: Text(
                      "Ein Match ist durch, wenn jemand ${_settings.targetScore} Punkte erreicht.",
                    ),
                    trailing: Text(
                      "${_settings.targetScore}",
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    onTap: _saving ? null : _editTargetScore,
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.local_bar_rounded),
                    title: const Text("Drinks abfragen"),
                    subtitle: const Text(
                      "Fragt nach dem Match solidarisch nach Bier, Pastis oder stabilem Nix.",
                    ),
                    value: _settings.drinksEnabled,
                    onChanged: _saving
                        ? null
                        : (value) => _applySettings(
                              _settings.copyWith(drinksEnabled: value),
                            ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.warning_amber_rounded),
                    title: const Text("Bestätigungsdialoge"),
                    subtitle: const Text(
                      "Steuert Rückfragen bei Abbruch, Archiv und Löschaktionen. Import und Total-Reset fragen trotzdem extra nach.",
                    ),
                    value: _settings.confirmDialogsEnabled,
                    onChanged: _saving
                        ? null
                        : (value) => _applySettings(
                              _settings.copyWith(
                                confirmDialogsEnabled: value,
                              ),
                            ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Daten-Selbstverteidigung",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.import_export_rounded),
                    title: const Text("Daten exportieren / importieren"),
                    subtitle: const Text(
                      "Zieh dir ein JSON-Backup oder spiele ein bestehendes Archiv wieder ein.",
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await widget.onOpenDataTransfer();
                      if (!mounted) return;
                      setState(() {
                        _settings = widget.getCurrentSettings();
                      });
                    },
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.info_outline_rounded),
                    title: const Text("App-Infos & Regeln"),
                    subtitle: const Text(
                      "Kurzer Überblick zu Gesamt-Saison, Unter-Saisons, Export und Wurfregeln.",
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => AppInfoScreen(settings: _settings),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Danger Zone",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Hier wohnt der große rote Knopf. Erst Backup ziehen, dann handeln.",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.delete_forever_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: const Text("Lokale Daten komplett zurücksetzen"),
                    subtitle: const Text(
                      "Entfernt Spieler:innen, Spiele, Saisons und Einstellungen vom Gerät.",
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await widget.onResetLocalData();
                      if (!mounted) return;
                      setState(() {
                        _settings = widget.getCurrentSettings();
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DataTransferScreen extends StatefulWidget {
  final String exportJson;
  final Future<void> Function(String rawJson) onImportJson;

  const DataTransferScreen({
    super.key,
    required this.exportJson,
    required this.onImportJson,
  });

  @override
  State<DataTransferScreen> createState() => _DataTransferScreenState();
}

class _DataTransferScreenState extends State<DataTransferScreen> {
  late final TextEditingController _exportController;
  final TextEditingController _importController = TextEditingController();
  bool _importing = false;
  String? _lastExportPath;
  String? _selectedImportPath;

  @override
  void initState() {
    super.initState();
    _exportController = TextEditingController(text: widget.exportJson);
  }

  @override
  void dispose() {
    _exportController.dispose();
    _importController.dispose();
    super.dispose();
  }

  Future<void> _copyExportJson() async {
    await Clipboard.setData(ClipboardData(text: widget.exportJson));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Archiv-JSON in die Zwischenablage kopiert.")),
    );
  }

  Future<void> _exportToFile() async {
    try {
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: "Archivdatei speichern",
        fileName: _defaultBackupFileName(),
        type: FileType.custom,
        allowedExtensions: const ["json"],
      );

      if (savePath == null) return;

      final file = File(savePath);
      await file.writeAsString(widget.exportJson);

      if (!mounted) return;
      setState(() {
        _lastExportPath = savePath;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Archivdatei gespeichert: $savePath")),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Datei-Export hat gerade nicht geklappt. Nutze sonst weiter das JSON-Backup.",
          ),
        ),
      );
    }
  }

  Future<void> _pasteClipboard() async {
    final clipboard = await Clipboard.getData("text/plain");
    final text = clipboard?.text;
    if (text == null || text.trim().isEmpty) return;
    setState(() {
      _importController.text = text;
      _selectedImportPath = null;
    });
  }

  Future<void> _pickImportFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: FileType.custom,
        allowedExtensions: const ["json"],
      );

      final path = result?.files.single.path;
      if (path == null) return;

      final raw = await File(path).readAsString();
      if (!mounted) return;
      setState(() {
        _selectedImportPath = path;
        _importController.text = raw;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Archivdatei geladen: $path")),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Datei-Import hat gerade nicht geklappt. Dann lieber klassisch per JSON.",
          ),
        ),
      );
    }
  }

  Future<void> _runImport() async {
    final raw = _importController.text.trim();
    if (raw.isEmpty) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Import starten?"),
        content: const Text(
          "Der Import ersetzt die aktuell lokal gespeicherten Daten der App vollständig.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text("Abbrechen"),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text("Importieren"),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    setState(() {
      _importing = true;
    });

    try {
      await widget.onImportJson(raw);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Import erfolgreich eingespielt.")),
      );
      Navigator.of(context).pop();
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Import fehlgeschlagen: ${error.message}")),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Import fehlgeschlagen. Bitte JSON prüfen."),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _importing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Daten-Selbstverteidigung"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Export",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Hier liegt dein aktuelles Archiv. Lokal, direkt, ohne Cloud-Gelaber.",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _exportController,
                    readOnly: true,
                    minLines: 8,
                    maxLines: 14,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _copyExportJson,
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text("Archiv-JSON kopieren"),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _exportToFile,
                    icon: const Icon(Icons.save_alt_rounded),
                    label: const Text("Als Datei speichern"),
                  ),
                  if (_lastExportPath != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      "Letzter Export: $_lastExportPath",
                      style: TextStyle(color: Colors.white.withAlpha(180)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Import",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Füge hier ein exportiertes JSON ein. Der Import überschreibt den aktuellen lokalen Stand komplett.",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                  if (_selectedImportPath != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      "Geladene Datei: $_selectedImportPath",
                      style: TextStyle(color: Colors.white.withAlpha(180)),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _importController,
                    minLines: 8,
                    maxLines: 14,
                    decoration: const InputDecoration(
                      hintText: "JSON hier einfügen",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _importing ? null : _pasteClipboard,
                          icon: const Icon(Icons.content_paste_go_rounded),
                          label: const Text("Aus Zwischenablage"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _importing ? null : _pickImportFile,
                          icon: const Icon(Icons.folder_open_rounded),
                          label: const Text("Datei wählen"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _importing ? null : _runImport,
                      icon: const Icon(Icons.download_rounded),
                      label: Text(
                        _importing ? "Import läuft..." : "Import starten",
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AppInfoScreen extends StatelessWidget {
  final AppSettingsData settings;

  const AppInfoScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    final entries = [
      (
        "Gesamt-Saison",
        "Die Gesamt-Saison ist das ewige Archiv. Dort landen alle lokal eingetragenen Matches, ohne Ausnahme und ohne bürgerlichen Formularfetisch."
      ),
      (
        "Unter-Saisons",
        "Unter-Saisons sind gespeicherte Filter-Bündnisse. Sie zeigen nur Spiele zwischen den ausgewählten Spieler:innen und bauen darauf ihre eigene ewige Tabelle."
      ),
      (
        "Match-Regeln",
        "Aktuell endet ein Match bei ${settings.targetScore} Punkten. Undo bleibt aktiv, damit hektische Würfe nicht zur historischen Fälschung werden."
      ),
      (
        "Drinks & Nachspiel",
        settings.drinksEnabled
            ? "Der Drink-Schritt ist gerade aktiv. Nach jedem Match fragt die App stabil nach Bier, Pastis oder gepflegtem Nix."
            : "Der Drink-Schritt ist gerade deaktiviert. Matches werden direkt gespeichert, ganz ohne Thekenprotokoll."
      ),
      (
        "Datenhaltung",
        "Alles bleibt lokal auf dem Gerät. Export und Import laufen als JSON oder direkt über Archivdateien, also ohne Cloud-Gehabe und proprietären Quatsch."
      ),
      (
        "Bestätigungen",
        settings.confirmDialogsEnabled
            ? "Lösch-, Archiv- und Abbruchaktionen fragen aktuell nach. Die App vertraut dir, aber nicht blind."
            : "Die normalen Rückfragen sind ausgeschaltet. Nur Import und Total-Reset ziehen weiterhin die Notbremse mit Extra-Nachfrage."
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("App-Infos & Regeln"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Was hier abgeht",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Kurze Lagebesprechung zur Antifaschistischen Boule-Aktion: lokal organisiert, kollektiv lesbar und ohne Datensilo-Murks.",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.$1,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(entry.$2),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PlayersManagementScreen extends StatefulWidget {
  final List<Player> Function() getPlayers;
  final List<MatchRecord> Function() getMatches;
  final Future<void> Function(Player player) onOpenPlayer;
  final Future<void> Function() onCreatePlayer;
  final Future<void> Function(Player player) onEditPlayer;
  final Future<void> Function(Player player) onDeletePlayer;
  final Future<void> Function(Player player) onMergePlayer;

  const PlayersManagementScreen({
    super.key,
    required this.getPlayers,
    required this.getMatches,
    required this.onOpenPlayer,
    required this.onCreatePlayer,
    required this.onEditPlayer,
    required this.onDeletePlayer,
    required this.onMergePlayer,
  });

  @override
  State<PlayersManagementScreen> createState() => _PlayersManagementScreenState();
}

class _PlayersManagementScreenState extends State<PlayersManagementScreen> {
  Future<void> _runAndRefresh(Future<void> Function() action) async {
    await action();
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _runWithPlayerAndRefresh(
    Future<void> Function(Player player) action,
    Player player,
  ) async {
    await action(player);
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Spieler:innen verwalten"),
      ),
      body: PlayersTab(
        players: widget.getPlayers(),
        matches: widget.getMatches(),
        onOpenPlayer: widget.onOpenPlayer,
        onCreatePlayer: () => _runAndRefresh(widget.onCreatePlayer),
        onEditPlayer: (player) =>
            _runWithPlayerAndRefresh(widget.onEditPlayer, player),
        onDeletePlayer: (player) =>
            _runWithPlayerAndRefresh(widget.onDeletePlayer, player),
        onMergePlayer: (player) =>
            _runWithPlayerAndRefresh(widget.onMergePlayer, player),
      ),
    );
  }
}

class SeasonsManagementScreen extends StatefulWidget {
  final List<Player> Function() getPlayers;
  final List<MatchRecord> Function() getMatches;
  final List<Season> Function() getSeasons;
  final String Function() getCurrentSeasonId;
  final Future<void> Function() onCreateSeason;
  final Future<void> Function(String seasonId) onSwitchSeason;
  final Future<void> Function(Season season) onEditSeason;
  final Future<void> Function(Season season) onToggleArchiveSeason;
  final Future<void> Function(Season season) onDeleteSeason;

  const SeasonsManagementScreen({
    super.key,
    required this.getPlayers,
    required this.getMatches,
    required this.getSeasons,
    required this.getCurrentSeasonId,
    required this.onCreateSeason,
    required this.onSwitchSeason,
    required this.onEditSeason,
    required this.onToggleArchiveSeason,
    required this.onDeleteSeason,
  });

  @override
  State<SeasonsManagementScreen> createState() => _SeasonsManagementScreenState();
}

class _SeasonsManagementScreenState extends State<SeasonsManagementScreen> {
  Future<void> _runAndRefresh(Future<void> Function() action) async {
    await action();
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _runWithSeasonAndRefresh(
    Future<void> Function(Season season) action,
    Season season,
  ) async {
    await action(season);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _switchAndRefresh(String seasonId) async {
    await widget.onSwitchSeason(seasonId);
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Saisons verwalten"),
      ),
      body: SeasonsTab(
        players: widget.getPlayers(),
        matches: widget.getMatches(),
        seasons: widget.getSeasons(),
        currentSeasonId: widget.getCurrentSeasonId(),
        onCreateSeason: () => _runAndRefresh(widget.onCreateSeason),
        onSwitchSeason: _switchAndRefresh,
        onEditSeason: (season) =>
            _runWithSeasonAndRefresh(widget.onEditSeason, season),
        onToggleArchiveSeason: (season) =>
            _runWithSeasonAndRefresh(widget.onToggleArchiveSeason, season),
        onDeleteSeason: (season) =>
            _runWithSeasonAndRefresh(widget.onDeleteSeason, season),
      ),
    );
  }
}

class PlayersTab extends StatelessWidget {
  final List<Player> players;
  final List<MatchRecord> matches;
  final Future<void> Function(Player player) onOpenPlayer;
  final Future<void> Function() onCreatePlayer;
  final Future<void> Function(Player player) onEditPlayer;
  final Future<void> Function(Player player) onDeletePlayer;
  final Future<void> Function(Player player) onMergePlayer;

  const PlayersTab({
    super.key,
    required this.players,
    required this.matches,
    required this.onOpenPlayer,
    required this.onCreatePlayer,
    required this.onEditPlayer,
    required this.onDeletePlayer,
    required this.onMergePlayer,
  });

  @override
  Widget build(BuildContext context) {
    final sortedPlayers = _sortedPlayers(players);
    final played = <String, int>{};
    final wins = <String, int>{};
    final lastMatch = <String, DateTime>{};

    for (final player in sortedPlayers) {
      played[player.id] = 0;
      wins[player.id] = 0;
    }

    for (final match in matches) {
      for (final playerId in [match.playerAId, match.playerBId]) {
        played[playerId] = (played[playerId] ?? 0) + 1;
        final currentDate = lastMatch[playerId];
        if (currentDate == null || match.date.isAfter(currentDate)) {
          lastMatch[playerId] = match.date;
        }
      }
      wins[match.winnerId] = (wins[match.winnerId] ?? 0) + 1;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Spieler:innen",
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  "${sortedPlayers.length} Namen in der App. Tipp auf eine Spieler:in für Bilanz, direkte Duelle und den ganz persönlichen Durstbericht.",
                  style: TextStyle(color: Colors.white.withAlpha(190)),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: onCreatePlayer,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text("Neue:r Spieler:in"),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (sortedPlayers.isEmpty)
          const _EmptyStateCard(
            icon: Icons.people_alt_rounded,
            title: "Noch kein Wurfkollektiv eingetragen",
            body:
                "Lege die ersten Spieler:innen an, damit die ewige Tabelle nicht wie eine verlassene Vollversammlung aussieht.",
          )
        else
          ...sortedPlayers.map((player) {
            final playedCount = played[player.id] ?? 0;
            final winCount = wins[player.id] ?? 0;
            final lastPlayedAt = lastMatch[player.id];

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: ListTile(
                  onTap: () => onOpenPlayer(player),
                  leading: CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.primary.withAlpha(40),
                    child: Text(
                      _initialsFromName(player.name),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  title: Text(
                    player.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    "$playedCount Spiele • $winCount Siege"
                    "${lastPlayedAt != null ? "\nLetztes Spiel: ${_fmtDate(lastPlayedAt)}" : ""}",
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      switch (value) {
                        case "edit":
                          await onEditPlayer(player);
                          break;
                        case "merge":
                          await onMergePlayer(player);
                          break;
                        case "delete":
                          await onDeletePlayer(player);
                          break;
                      }
                    },
                    itemBuilder: (ctx) => [
                      const PopupMenuItem(
                        value: "edit",
                        child: Text("Bearbeiten"),
                      ),
                      if (sortedPlayers.length > 1)
                        const PopupMenuItem(
                          value: "merge",
                          child: Text("Zusammenführen"),
                        ),
                      const PopupMenuItem(
                        value: "delete",
                        child: Text("Löschen"),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class SeasonsTab extends StatelessWidget {
  final List<Player> players;
  final List<MatchRecord> matches;
  final List<Season> seasons;
  final String currentSeasonId;
  final Future<void> Function() onCreateSeason;
  final Future<void> Function(String seasonId) onSwitchSeason;
  final Future<void> Function(Season season) onEditSeason;
  final Future<void> Function(Season season) onToggleArchiveSeason;
  final Future<void> Function(Season season) onDeleteSeason;

  const SeasonsTab({
    super.key,
    required this.players,
    required this.matches,
    required this.seasons,
    required this.currentSeasonId,
    required this.onCreateSeason,
    required this.onSwitchSeason,
    required this.onEditSeason,
    required this.onToggleArchiveSeason,
    required this.onDeleteSeason,
  });

  @override
  Widget build(BuildContext context) {
    final summaries = _sortedSeasons(seasons)
        .map(
          (season) => _SeasonSummary(
            season: season,
            players: _playersForSeason(players, season),
            matches: _matchesForSeason(matches, season),
          ),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Saisons", style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  "Lege benannte Gruppen von Spieler:innen an und wechsle zwischen ihren Auswertungen.",
                  style: TextStyle(color: Colors.white.withAlpha(190)),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: onCreateSeason,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text("Neue Saison"),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...summaries.map((summary) {
          final season = summary.season;
          final isActive = season.id == currentSeasonId;
          final participantNames = season.participantIds.isEmpty
              ? "Alle Spieler:innen"
              : summary.players.map((player) => player.name).join(", ");

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: isActive
                      ? Theme.of(context).colorScheme.primary.withAlpha(18)
                      : null,
                  border: Border.all(
                    color: isActive
                        ? Theme.of(context).colorScheme.primary.withAlpha(120)
                        : Colors.white.withAlpha(18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            season.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: "Bearbeiten",
                          onPressed: () => onEditSeason(season),
                          icon: const Icon(Icons.edit_rounded),
                        ),
                        if (!_isOverallSeason(season))
                          IconButton(
                            tooltip: season.closedAt == null
                                ? "Archivieren"
                                : "Archivierung aufheben",
                            onPressed: () => onToggleArchiveSeason(season),
                            icon: Icon(
                              season.closedAt == null
                                  ? Icons.archive_outlined
                                  : Icons.unarchive_rounded,
                            ),
                          ),
                        IconButton(
                          tooltip: _isOverallSeason(season)
                              ? "Über-Saison löschen"
                              : "Saison löschen",
                          onPressed: () => onDeleteSeason(season),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _seasonStatusPill(
                          context,
                          label: isActive ? "Gerade aktiv" : "Wählbar",
                          highlighted: isActive,
                        ),
                        _seasonStatusPill(
                          context,
                          label: _isOverallSeason(season)
                              ? "Gesamt-Archiv"
                              : "Filter-Bündnis",
                        ),
                        if (season.closedAt != null)
                          _seasonStatusPill(
                            context,
                            label: "Archiviert",
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "${summary.matches.length} Spiele • ${summary.players.length} Spieler:innen",
                    ),
                    const SizedBox(height: 6),
                    Text(
                      participantNames,
                      style: TextStyle(color: Colors.white.withAlpha(190)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      season.closedAt == null
                          ? "Status: aktiv und wurfbereit"
                          : "Status: archiviert seit ${_fmtDate(season.closedAt!)}",
                      style: TextStyle(color: Colors.white.withAlpha(170)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Erstellt: ${_fmtDate(season.createdAt)}",
                      style: TextStyle(color: Colors.white.withAlpha(170)),
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonal(
                        onPressed: isActive ? null : () => onSwitchSeason(season.id),
                        child: Text(isActive ? "Aktiv" : "Öffnen"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _seasonStatusPill(
    BuildContext context, {
    required String label,
    bool highlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted
            ? Theme.of(context).colorScheme.primary.withAlpha(40)
            : Colors.white.withAlpha(10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlighted
              ? Theme.of(context).colorScheme.primary.withAlpha(120)
              : Colors.white.withAlpha(18),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _Stats {
  final Player player;
  int played = 0;
  int wins = 0;
  int losses = 0;

  _Stats({required this.player});

  double get winRate => played == 0 ? 0.0 : wins / played;
}

/// =====================
/// HISTORY (alle Matches, löschen)
/// =====================
class HistoryTab extends StatefulWidget {
  final String title;
  final List<Player> players;
  final List<MatchRecord> matches;
  final List<Season> seasons;
  final String initialSeasonId;
  final ValueChanged<MatchRecord> onOpenMatch;
  final Future<void> Function(MatchRecord match) onDelete;

  const HistoryTab({
    super.key,
    required this.title,
    required this.players,
    required this.matches,
    required this.seasons,
    required this.initialSeasonId,
    required this.onOpenMatch,
    required this.onDelete,
  });

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  late final TextEditingController _searchController;
  late String _selectedSeasonId;
  String? _selectedPlayerId;
  _HistoryDateRange _selectedDateRange = _HistoryDateRange.all;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _selectedSeasonId = widget.initialSeasonId;
  }

  @override
  void didUpdateWidget(covariant HistoryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSeasonId != widget.initialSeasonId) {
      _selectedSeasonId = widget.initialSeasonId;
    }
    if (!widget.seasons.any((season) => season.id == _selectedSeasonId)) {
      _selectedSeasonId = widget.seasons.first.id;
    }
    if (_selectedPlayerId != null &&
        !widget.players.any((player) => player.id == _selectedPlayerId)) {
      _selectedPlayerId = null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedSeason = widget.seasons.firstWhere(
      (season) => season.id == _selectedSeasonId,
      orElse: () => widget.seasons.first,
    );
    final seasonPlayers = _playersForSeason(widget.players, selectedSeason);
    final effectivePlayerId = seasonPlayers.any(
      (player) => player.id == _selectedPlayerId,
    )
        ? _selectedPlayerId
        : null;
    final query = _searchController.text.trim().toLowerCase();
    final now = DateTime.now();
    final cutoff = switch (_selectedDateRange) {
      _HistoryDateRange.all => null,
      _HistoryDateRange.week => now.subtract(const Duration(days: 7)),
      _HistoryDateRange.month => now.subtract(const Duration(days: 30)),
      _HistoryDateRange.year => DateTime(now.year, 1, 1),
    };

    final filteredMatches = _sortedMatches(
      _matchesForSeason(widget.matches, selectedSeason).where((match) {
        if (effectivePlayerId != null &&
            match.playerAId != effectivePlayerId &&
            match.playerBId != effectivePlayerId) {
          return false;
        }
        if (cutoff != null && match.date.isBefore(cutoff)) {
          return false;
        }
        if (query.isEmpty) return true;

        final playerA = _playerOrUnknown(widget.players, match.playerAId).name.toLowerCase();
        final playerB = _playerOrUnknown(widget.players, match.playerBId).name.toLowerCase();
        final winner = _playerOrUnknown(widget.players, match.winnerId).name.toLowerCase();
        final haystack = [
          playerA,
          playerB,
          winner,
          _fmtDate(match.date).toLowerCase(),
          "${match.scoreA}:${match.scoreB}",
          if (match.rallies.isNotEmpty) match.rallies.last.toLowerCase(),
        ].join(" ");

        return haystack.contains(query);
      }).toList(),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  "${filteredMatches.length} Treffer im Archiv. Such nach Namen, Scores oder der letzten Aufnahme und filtere nach Bündnis, Person oder Zeitraum.",
                  style: TextStyle(color: Colors.white.withAlpha(190)),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: "Suche nach Spieler:innen, Score oder Aufnahmelog",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey("history-season-$_selectedSeasonId"),
                        initialValue: _selectedSeasonId,
                        decoration: const InputDecoration(
                          labelText: "Saison",
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: _sortedSeasons(widget.seasons)
                            .map(
                              (season) => DropdownMenuItem(
                                value: season.id,
                                child: Text(season.name),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _selectedSeasonId = value;
                            _selectedPlayerId = null;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        key: ValueKey("history-player-$effectivePlayerId"),
                        initialValue: effectivePlayerId,
                        decoration: const InputDecoration(
                          labelText: "Spieler:in",
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text("Alle Spieler:innen"),
                          ),
                          ..._sortedPlayers(seasonPlayers).map(
                            (player) => DropdownMenuItem<String?>(
                              value: player.id,
                              child: Text(player.name),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedPlayerId = value;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _HistoryDateRange.values
                      .map(
                        (range) => ChoiceChip(
                          label: Text(_historyDateRangeLabel(range)),
                          selected: _selectedDateRange == range,
                          onSelected: (_) {
                            setState(() {
                              _selectedDateRange = range;
                            });
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: filteredMatches.isEmpty
              ? const _EmptyStateCard(
                  key: ValueKey("history-empty"),
                  icon: Icons.history_toggle_off_rounded,
                  title: "Gerade keine Treffer",
                  body:
                      "Für diese Filterlage liegt im Archiv nichts rum. Wechsel das Bündnis oder lockere die Suche, dann taucht wieder Material auf.",
                )
              : Column(
                  key: ValueKey(
                    "history-${filteredMatches.length}-$effectivePlayerId-${_selectedDateRange.name}-${selectedSeason.id}-$query",
                  ),
                  children: filteredMatches.map((m) {
                    final a = _playerOrUnknown(widget.players, m.playerAId);
                    final b = _playerOrUnknown(widget.players, m.playerBId);
                    final winnerName = m.winnerId == a.id ? a.name : b.name;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withAlpha(20)),
                        ),
                        child: ListTile(
                          onTap: () => widget.onOpenMatch(m),
                          title: Text("${a.name} vs ${b.name}"),
                          subtitle: Text(
                            "${_fmtDate(m.date)} • Sieger:in: $winnerName"
                            "${(m.rallies.isNotEmpty) ? "\nLetzte Aufnahme: ${m.rallies.last}" : ""}",
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "${m.scoreA}:${m.scoreB}",
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(width: 10),
                              IconButton(
                                tooltip: "Löschen",
                                onPressed: () => widget.onDelete(m),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

String _fmtDate(DateTime d) {
  String two(int x) => x.toString().padLeft(2, "0");
  return "${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}";
}

String _defaultBackupFileName() {
  final now = DateTime.now();
  String two(int x) => x.toString().padLeft(2, "0");
  return "antifaschistische_boule_aktion_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}.json";
}

/// =====================
/// DRINKS TAB (ewiger Counter)
/// =====================
class DrinksTab extends StatelessWidget {
  final String title;
  final List<Player> players;
  final List<MatchRecord> matches;

  const DrinksTab({
    super.key,
    required this.title,
    required this.players,
    required this.matches,
  });

  @override
  Widget build(BuildContext context) {
    final counts = <String, _DrinkCount>{};
    for (final p in players) {
      counts[p.id] = _DrinkCount(player: p);
    }

    for (final m in matches) {
      for (final entry in m.drinks.entries) {
        final c = counts[entry.key];
        if (c == null) continue;
        switch (entry.value) {
          case DrinkType.pastis:
            c.pastis++;
            break;
          case DrinkType.bier:
            c.bier++;
            break;
          case DrinkType.none:
            c.nix++;
            break;
        }
      }
    }

    final rows = counts.values.toList()
      ..sort((a, b) => (b.pastis + b.bier).compareTo(a.pastis + a.bier));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const Text("Noch keine Daten.")
                else
                  ...rows.map((r) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(r.player.name,
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                          _pill(context, Icons.local_bar_rounded, "${r.pastis}"),
                          const SizedBox(width: 8),
                          _pill(context, Icons.sports_bar_rounded, "${r.bier}"),
                          const SizedBox(width: 8),
                          _pill(context, Icons.block_rounded, "${r.nix}"),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _pill(BuildContext context, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withAlpha(20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _DrinkCount {
  final Player player;
  int pastis = 0;
  int bier = 0;
  int nix = 0;

  _DrinkCount({required this.player});
}
/// =====================
/// WIKI TAB (Boule Begriffe)
/// =====================
class WikiTab extends StatelessWidget {
  WikiTab({super.key});

  final List<_WikiEntry> _entries = [
    _WikiEntry(
      term: "Duplette",
      short: "Zwei Kugeln pro Spieler:in. Doppelter Ärger, doppelte Liebe.",
      details:
          "In der Duplette hat jede Person zwei Kugeln. Oft die Einsteiger-Disziplin: übersichtlich, schnell, trotzdem taktisch.\n\nPro-Tipp: Wenn du nur zwei Kugeln hast, ist jede Entscheidung eine Weltanschauung.",
    ),
    _WikiEntry(
      term: "Tête-à-tête",
      short: "Eins gegen eins. Egos, Präzision, Drama.",
      details:
          "Jede Person spielt allein (meist 3 Kugeln). Fehler fühlen sich doppelt so persönlich an, Siege auch.",
    ),
    _WikiEntry(
      term: "Triplette",
      short: "Drei pro Team. Teamwork oder Chaos — beides ist Tradition.",
      details:
          "Typisch: 3v3 mit je 2 Kugeln pro Person. Rollen verteilen (Leger/Schießer/Mix) macht plötzlich Sinn.",
    ),
    _WikiEntry(
      term: "Cochonnet (Schweinchen)",
      short: "Das kleine Ziel. Alle tun so, als wäre es unschuldig.",
      details:
          "Das Cochonnet ist die kleine Holzkugel (oder Kunststoff), auf die gelegt/geschossen wird. Ohne Schweinchen kein Spiel — ohne Streit auch nicht.",
    ),
    _WikiEntry(
      term: "Mêlée",
      short: "Zufallsteams. Freundschaften werden getestet.",
      details:
          "Teams werden gelost und oft nach jeder Aufnahme neu gemischt. Sehr gut für Turniere und soziale Durchmischung.",
    ),
    _WikiEntry(
      term: "Legen (Pointing)",
      short: "Kugel so nah ans Schweinchen wie möglich. Zen-Moment oder Wutanfall.",
      details:
          "Der 'Leger' versucht, die Kugel kontrolliert zu platzieren (Rollen, Halbbogen, hoher Bogen). Ziel: Punkt holen oder Gegner blockieren.",
    ),
    _WikiEntry(
      term: "Schießen (Shooting)",
      short: "Gegnerkugel wegknallen. Applaus garantiert.",
      details:
          "Der 'Schießer' entfernt gegnerische Kugeln oder spielt einen Carreau. Risiko: spektakulär daneben ist auch spektakulär.",
    ),
    _WikiEntry(
      term: "Carreau",
      short: "Königsklasse: triffst die Kugel und deine bleibt auf deren Platz.",
      details:
          "Beim idealen Carreau ersetzt deine Kugel die getroffene gegnerische Kugel (die fliegt raus). Das ist die Sorte Moment, über die man Wochen spricht.",
    ),
    _WikiEntry(
      term: "Biberon",
      short: "Kugel direkt an der Sau. Schwer wegzukriegen.",
      details:
          "Ein Biberon liegt quasi am Cochonnet. Gegnerische Optionen: perfektes Schießen — oder sehr kreative Ausreden.",
    ),
    _WikiEntry(
      term: "Fanny",
      short: "0 zu 13 verlieren. Traditionell: 'Fanny küssen'.",
      details:
          "Je nach Region/Gruppe muss die Fanny (meist ein Bild/Logo) geküsst werden. Bei euch vielleicht eher: solidarische Umarmung und Pastis.",
    ),
    _WikiEntry(
      term: "Terrain",
      short: "Der Platz. Unebenheit ist kein Bug, ist Feature.",
      details:
          "Boule liebt Schotter, Wurzeln, Löcher, Kanten. Wer 'perfekten Boden' will, hat Petanque nicht verstanden (oder spielt Hallensport).",
    ),
    _WikiEntry(
      term: "Aufnahme (Mène)",
      short: "Eine Runde bis alle Kugeln gespielt sind.",
      details:
          "Eine Aufnahme endet, wenn beide Teams alle Kugeln geworfen haben. Danach werden Punkte gezählt — und Geschichten erfunden.",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Boule Wiki", style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  "Fachbegriffe um mit den Boule-Atzen mithalten zu können!",
                  style: TextStyle(color: Colors.white.withAlpha(191)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ..._entries.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ExpansionTile(
                collapsedIconColor: Theme.of(context).colorScheme.primary,
                iconColor: Theme.of(context).colorScheme.primary,
                title: Text(e.term, style: const TextStyle(fontWeight: FontWeight.w900)),
                subtitle: Text(e.short),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [Text(e.details)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WikiEntry {
  final String term;
  final String short;
  final String details;

  const _WikiEntry({required this.term, required this.short, required this.details});
}
