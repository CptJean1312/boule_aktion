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

String _defaultBackupFileName() {
  final now = DateTime.now();
  String two(int x) => x.toString().padLeft(2, "0");
  return "antifaschistische_boule_aktion_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}.json";
}
