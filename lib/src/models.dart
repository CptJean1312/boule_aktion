part of '../main.dart';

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
  final String winnerId;
  final Map<String, DrinkType> drinks;
  final List<String> rallies;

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

  MatchRecord copyWith({
    DateTime? date,
    String? playerAId,
    String? playerBId,
    int? scoreA,
    int? scoreB,
    String? winnerId,
    Map<String, DrinkType>? drinks,
    List<String>? rallies,
  }) {
    return MatchRecord(
      id: id,
      date: date ?? this.date,
      playerAId: playerAId ?? this.playerAId,
      playerBId: playerBId ?? this.playerBId,
      scoreA: scoreA ?? this.scoreA,
      scoreB: scoreB ?? this.scoreB,
      winnerId: winnerId ?? this.winnerId,
      drinks: drinks ?? this.drinks,
      rallies: rallies ?? this.rallies,
    );
  }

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
  final bool homeIntroDismissed;

  const AppSettingsData({
    required this.targetScore,
    required this.drinksEnabled,
    required this.confirmDialogsEnabled,
    required this.homeIntroDismissed,
  });

  const AppSettingsData.defaults()
      : targetScore = 13,
        drinksEnabled = true,
        confirmDialogsEnabled = true,
        homeIntroDismissed = false;

  AppSettingsData copyWith({
    int? targetScore,
    bool? drinksEnabled,
    bool? confirmDialogsEnabled,
    bool? homeIntroDismissed,
  }) {
    return AppSettingsData(
      targetScore: targetScore ?? this.targetScore,
      drinksEnabled: drinksEnabled ?? this.drinksEnabled,
      confirmDialogsEnabled:
          confirmDialogsEnabled ?? this.confirmDialogsEnabled,
      homeIntroDismissed: homeIntroDismissed ?? this.homeIntroDismissed,
    );
  }

  Map<String, dynamic> toJson() => {
        "targetScore": targetScore,
        "drinksEnabled": drinksEnabled,
        "confirmDialogsEnabled": confirmDialogsEnabled,
        "homeIntroDismissed": homeIntroDismissed,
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
      homeIntroDismissed: j["homeIntroDismissed"] == true,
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
