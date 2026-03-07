part of '../main.dart';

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
                  Text("Drinks", style: Theme.of(context).textTheme.titleLarge),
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

        final playerA = _playerOrUnknown(
          widget.players,
          match.playerAId,
        ).name.toLowerCase();
        final playerB = _playerOrUnknown(
          widget.players,
          match.playerBId,
        ).name.toLowerCase();
        final winner = _playerOrUnknown(
          widget.players,
          match.winnerId,
        ).name.toLowerCase();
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
                            child: Text(
                              r.player.name,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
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
