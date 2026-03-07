part of '../main.dart';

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

class _PlayerPerformanceStats {
  final Player player;
  int played = 0;
  int wins = 0;
  int losses = 0;
  int pointsFor = 0;
  int pointsAgainst = 0;
  int fannyWins = 0;
  int fannyLosses = 0;
  int matchesLast30Days = 0;
  int currentStreak = 0;
  int bestWinStreak = 0;
  int bestLossStreak = 0;
  DateTime? firstMatchAt;
  DateTime? lastMatchAt;

  _PlayerPerformanceStats({required this.player});

  double get winRate => played == 0 ? 0.0 : wins / played;
  int get pointDiff => pointsFor - pointsAgainst;
}

List<_PlayerPerformanceStats> _buildLeaderboardStats(
  List<Player> players,
  List<MatchRecord> matches,
) {
  final rows = players
      .map((player) => _buildPlayerPerformanceStats(player, matches))
      .toList();

  rows.sort((a, b) {
    final winDiff = b.wins.compareTo(a.wins);
    if (winDiff != 0) return winDiff;

    final pointDiff = b.pointDiff.compareTo(a.pointDiff);
    if (pointDiff != 0) return pointDiff;

    final rateDiff = b.winRate.compareTo(a.winRate);
    if (rateDiff != 0) return rateDiff;

    final playedDiff = b.played.compareTo(a.played);
    if (playedDiff != 0) return playedDiff;

    return a.player.name.toLowerCase().compareTo(b.player.name.toLowerCase());
  });

  return rows;
}

_PlayerPerformanceStats _buildPlayerPerformanceStats(
  Player player,
  List<MatchRecord> matches,
) {
  final stats = _PlayerPerformanceStats(player: player);
  final playerMatches = matches
      .where(
        (match) => match.playerAId == player.id || match.playerBId == player.id,
      )
      .toList();
  if (playerMatches.isEmpty) {
    return stats;
  }

  final cutoff30 = DateTime.now().subtract(const Duration(days: 30));

  for (final match in playerMatches) {
    final pointsFor = _pointsForPlayer(match, player.id);
    final pointsAgainst = _pointsAgainstPlayer(match, player.id);
    final won = _didPlayerWin(match, player.id);

    stats.played++;
    stats.pointsFor += pointsFor;
    stats.pointsAgainst += pointsAgainst;
    stats.firstMatchAt = stats.firstMatchAt == null ||
            match.date.isBefore(stats.firstMatchAt!)
        ? match.date
        : stats.firstMatchAt;
    stats.lastMatchAt = stats.lastMatchAt == null ||
            match.date.isAfter(stats.lastMatchAt!)
        ? match.date
        : stats.lastMatchAt;

    if (!match.date.isBefore(cutoff30)) {
      stats.matchesLast30Days++;
    }

    if (won) {
      stats.wins++;
      if (_isFannyResult(winnerScore: pointsFor, loserScore: pointsAgainst)) {
        stats.fannyWins++;
      }
    } else {
      stats.losses++;
      if (_isFannyResult(winnerScore: pointsAgainst, loserScore: pointsFor)) {
        stats.fannyLosses++;
      }
    }
  }

  final newestFirst = _sortedMatches(playerMatches);
  if (newestFirst.isNotEmpty) {
    final latestWasWin = _didPlayerWin(newestFirst.first, player.id);
    var streak = 0;
    for (final match in newestFirst) {
      final won = _didPlayerWin(match, player.id);
      if (won != latestWasWin) break;
      streak++;
    }
    stats.currentStreak = latestWasWin ? streak : -streak;
  }

  final oldestFirst = [...playerMatches]
    ..sort((a, b) => a.date.compareTo(b.date));
  var winRun = 0;
  var lossRun = 0;
  for (final match in oldestFirst) {
    if (_didPlayerWin(match, player.id)) {
      winRun++;
      lossRun = 0;
      if (winRun > stats.bestWinStreak) {
        stats.bestWinStreak = winRun;
      }
    } else {
      lossRun++;
      winRun = 0;
      if (lossRun > stats.bestLossStreak) {
        stats.bestLossStreak = lossRun;
      }
    }
  }

  return stats;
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

String _fmtDate(DateTime d) {
  String two(int x) => x.toString().padLeft(2, "0");
  return "${two(d.day)}.${two(d.month)}.${d.year} ${two(d.hour)}:${two(d.minute)}";
}

bool _didPlayerWin(MatchRecord match, String playerId) {
  return match.winnerId == playerId;
}

int _pointsForPlayer(MatchRecord match, String playerId) {
  if (match.playerAId == playerId) return match.scoreA;
  if (match.playerBId == playerId) return match.scoreB;
  return 0;
}

int _pointsAgainstPlayer(MatchRecord match, String playerId) {
  if (match.playerAId == playerId) return match.scoreB;
  if (match.playerBId == playerId) return match.scoreA;
  return 0;
}

bool _isFannyResult({
  required int winnerScore,
  required int loserScore,
}) {
  return winnerScore > 0 && loserScore == 0;
}

String _formatSignedInt(int value) {
  if (value > 0) return "+$value";
  return "$value";
}

String _streakLabel(int streak, {bool compact = false}) {
  if (streak == 0) {
    return compact ? "keine" : "Keine Serie";
  }

  final count = streak.abs();
  if (compact) {
    return streak > 0 ? "W$count" : "N$count";
  }

  return streak > 0
      ? "$count Siege in Folge"
      : "$count Niederlagen in Folge";
}

Future<void> _copyTextToClipboard(
  BuildContext context, {
  required String text,
  required String successMessage,
}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(successMessage)),
  );
}

String _buildLeaderboardShareText({
  required String seasonName,
  required List<Player> players,
  required List<MatchRecord> matches,
}) {
  final rows = _buildLeaderboardStats(players, matches)
      .where((entry) => entry.played > 0)
      .toList();

  return [
    "Antifaschistische Boule Aktion",
    "Ewige Tabelle: $seasonName",
    "Stand: ${_fmtDate(DateTime.now())}",
    if (rows.isEmpty)
      "Noch keine Spiele im Archiv."
    else
      ...rows.asMap().entries.map(
        (entry) {
          final rank = entry.key + 1;
          final row = entry.value;
          final quote = (row.winRate * 100).toStringAsFixed(0);
          return "$rank. ${row.player.name} ${row.wins}-${row.losses} • "
              "${_formatSignedInt(row.pointDiff)} Punkte • $quote% • "
              "Serie ${_streakLabel(row.currentStreak, compact: true)}";
        },
      ),
  ].join("\n");
}

String _buildMatchShareText({
  required MatchRecord match,
  required List<Player> players,
}) {
  final playerA = _playerOrUnknown(players, match.playerAId);
  final playerB = _playerOrUnknown(players, match.playerBId);
  final winner = match.winnerId == playerA.id ? playerA : playerB;
  final drinkA = match.drinks[playerA.id] ?? DrinkType.none;
  final drinkB = match.drinks[playerB.id] ?? DrinkType.none;

  return [
    "Antifaschistische Boule Aktion",
    "${playerA.name} vs ${playerB.name}",
    "Ergebnis: ${match.scoreA}:${match.scoreB}",
    "Sieger:in: ${winner.name}",
    "Datum: ${_fmtDate(match.date)}",
    "Drinks: ${playerA.name} ${drinkLabel(drinkA)} • ${playerB.name} ${drinkLabel(drinkB)}",
    if (match.rallies.isNotEmpty) "Letzte Aufnahme: ${match.rallies.last}",
  ].join("\n");
}

String _buildPlayerShareText({
  required String playerId,
  required List<Player> players,
  required List<MatchRecord> matches,
}) {
  final player = _playerOrUnknown(players, playerId);
  final performance = _buildPlayerPerformanceStats(player, matches);
  final duels = <String, _HeadToHeadStats>{};

  for (final match in matches.where(
    (entry) => entry.playerAId == playerId || entry.playerBId == playerId,
  )) {
    final opponentId =
        match.playerAId == playerId ? match.playerBId : match.playerAId;
    final duel = duels.putIfAbsent(
      opponentId,
      () => _HeadToHeadStats(opponent: _playerOrUnknown(players, opponentId)),
    );
    duel.played++;
    if (_didPlayerWin(match, playerId)) {
      duel.wins++;
    } else {
      duel.losses++;
    }
  }

  final favoriteOpponent = duels.values.isEmpty
      ? null
      : (duels.values.toList()
        ..sort((a, b) => b.played.compareTo(a.played))).first;

  return [
    "Antifaschistische Boule Aktion",
    "Spieler:innen-Profil: ${player.name}",
    "Spiele: ${performance.played}",
    "Bilanz: ${performance.wins}-${performance.losses}",
    "Quote: ${(performance.winRate * 100).toStringAsFixed(0)}%",
    "Punktedifferenz: ${_formatSignedInt(performance.pointDiff)}",
    "Aktuelle Serie: ${_streakLabel(performance.currentStreak)}",
    "Fannys: ${performance.fannyWins} verteilt, ${performance.fannyLosses} kassiert",
    "30-Tage-Aktivität: ${performance.matchesLast30Days} Spiele",
    if (favoriteOpponent != null)
      "Lieblingsgegner:in: ${favoriteOpponent.opponent.name} (${favoriteOpponent.played} Duelle)",
    if (performance.lastMatchAt != null)
      "Letzter Wurf: ${_fmtDate(performance.lastMatchAt!)}",
  ].join("\n");
}

String _defaultBackupFileName() {
  final now = DateTime.now();
  String two(int x) => x.toString().padLeft(2, "0");
  return "antifaschistische_boule_aktion_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}.json";
}
