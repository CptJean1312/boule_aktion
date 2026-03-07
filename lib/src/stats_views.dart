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
    final rows = _buildLeaderboardStats(players, matches);
    final activeRows = rows.where((entry) => entry.played > 0).toList();
    final totalPoints = matches.fold<int>(
      0,
      (sum, match) => sum + match.scoreA + match.scoreB,
    );
    final leader = activeRows.isEmpty ? null : activeRows.first;
    final mostActive = activeRows.isEmpty
        ? null
        : activeRows.reduce((best, current) {
            if (current.played != best.played) {
              return current.played > best.played ? current : best;
            }
            final bestLast = best.lastMatchAt;
            final currentLast = current.lastMatchAt;
            if (bestLast == null) return current;
            if (currentLast == null) return best;
            return currentLast.isAfter(bestLast) ? current : best;
          });
    final lastMatchAt = matches.isEmpty ? null : _sortedMatches(matches).first.date;

    return ListView(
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
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: "Tabelle kopieren",
                      onPressed: () => _copyTextToClipboard(
                        context,
                        text: _buildLeaderboardShareText(
                          seasonName: title.replaceFirst("Ewige Tabelle: ", ""),
                          players: players,
                          matches: matches,
                        ),
                        successMessage:
                            "Ewige Tabelle in die Zwischenablage gejagt.",
                      ),
                      icon: const Icon(Icons.ios_share_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _overviewPill(
                      context,
                      icon: Icons.sports_handball_rounded,
                      label: "Spiele",
                      value: "${matches.length}",
                    ),
                    _overviewPill(
                      context,
                      icon: Icons.groups_rounded,
                      label: "Spieler:innen",
                      value: "${players.length}",
                    ),
                    _overviewPill(
                      context,
                      icon: Icons.scatter_plot_rounded,
                      label: "Punkte",
                      value: "$totalPoints",
                    ),
                  ],
                ),
                if (leader != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    "Gerade vorne: ${leader.player.name} mit ${leader.wins} Siegen und ${_formatSignedInt(leader.pointDiff)} Punkten.",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                ],
                if (mostActive != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    "Am meisten auf dem Platz: ${mostActive.player.name} mit ${mostActive.played} Spielen.",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                ],
                if (lastMatchAt != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    "Letzter protokollierter Wurf: ${_fmtDate(lastMatchAt)}",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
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
                Text("Rangliste", style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (rows.isEmpty)
                  const Text("Noch keine Daten.")
                else
                  ...rows.asMap().entries.map((e) {
                    final rank = e.key + 1;
                    final s = e.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(8),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withAlpha(16)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.player.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    s.played == 0
                                        ? "Noch kein Spiel in dieser Auswahl."
                                        : "Punkte ${_formatSignedInt(s.pointDiff)} • Serie ${_streakLabel(s.currentStreak, compact: true)} • Fannys ${s.fannyWins}:${s.fannyLosses}",
                                    style: TextStyle(
                                      color: Colors.white.withAlpha(180),
                                    ),
                                  ),
                                  if (s.lastMatchAt != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      "Letzter Wurf: ${_fmtDate(s.lastMatchAt!)}",
                                      style: TextStyle(
                                        color: Colors.white.withAlpha(150),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  "${s.wins}-${s.losses}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "${(s.winRate * 100).toStringAsFixed(0)}%",
                                  style: TextStyle(
                                    color: Colors.white.withAlpha(180),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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

  Widget _overviewPill(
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

class MatchDetailScreen extends StatelessWidget {
  final MatchRecord match;
  final List<Player> players;
  final Future<bool> Function(MatchRecord match) onEditMatch;

  const MatchDetailScreen({
    super.key,
    required this.match,
    required this.players,
    required this.onEditMatch,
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
        actions: [
          IconButton(
            tooltip: "Match kopieren",
            onPressed: () => _copyTextToClipboard(
              context,
              text: _buildMatchShareText(
                match: match,
                players: players,
              ),
              successMessage: "Match-Details in die Zwischenablage gejagt.",
            ),
            icon: const Icon(Icons.ios_share_rounded),
          ),
          IconButton(
            tooltip: "Nachbearbeiten",
            onPressed: () async {
              final didEdit = await onEditMatch(match);
              if (didEdit && context.mounted) {
                Navigator.of(context).pop();
              }
            },
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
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

class EditMatchScreen extends StatefulWidget {
  final MatchRecord match;
  final List<Player> players;

  const EditMatchScreen({
    super.key,
    required this.match,
    required this.players,
  });

  @override
  State<EditMatchScreen> createState() => _EditMatchScreenState();
}

class _EditMatchScreenState extends State<EditMatchScreen> {
  late final TextEditingController _scoreAController;
  late final TextEditingController _scoreBController;
  late String _playerAId;
  late String _playerBId;
  late DateTime _dateTime;
  late DrinkType _drinkA;
  late DrinkType _drinkB;

  List<Player> get _availablePlayers {
    final byId = <String, Player>{for (final player in widget.players) player.id: player};
    byId.putIfAbsent(
      widget.match.playerAId,
      () => _playerOrUnknown(widget.players, widget.match.playerAId),
    );
    byId.putIfAbsent(
      widget.match.playerBId,
      () => _playerOrUnknown(widget.players, widget.match.playerBId),
    );
    return _sortedPlayers(byId.values.toList());
  }

  int? get _scoreA => int.tryParse(_scoreAController.text.trim());
  int? get _scoreB => int.tryParse(_scoreBController.text.trim());

  bool get _canSave {
    if (_playerAId == _playerBId) return false;
    if (_scoreA == null || _scoreB == null) return false;
    if (_scoreA == _scoreB) return false;
    return true;
  }

  String? get _validationText {
    if (_playerAId == _playerBId) {
      return "Ein Match braucht zwei verschiedene Spieler:innen.";
    }
    if (_scoreA == null || _scoreB == null) {
      return "Bitte trag für beide Seiten einen stabilen Score ein.";
    }
    if (_scoreA == _scoreB) {
      return "Gleichstand geht hier nicht, weil das Archiv eine Sieger:in braucht.";
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _playerAId = widget.match.playerAId;
    _playerBId = widget.match.playerBId;
    _dateTime = widget.match.date;
    _drinkA = widget.match.drinks[_playerAId] ?? DrinkType.none;
    _drinkB = widget.match.drinks[_playerBId] ?? DrinkType.none;
    _scoreAController = TextEditingController(text: "${widget.match.scoreA}");
    _scoreBController = TextEditingController(text: "${widget.match.scoreB}");
  }

  @override
  void dispose() {
    _scoreAController.dispose();
    _scoreBController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _dateTime.hour,
        _dateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _updatePlayerA(String? playerId) {
    if (playerId == null) return;
    setState(() {
      _playerAId = playerId;
      _drinkA = widget.match.drinks[playerId] ?? DrinkType.none;
    });
  }

  void _updatePlayerB(String? playerId) {
    if (playerId == null) return;
    setState(() {
      _playerBId = playerId;
      _drinkB = widget.match.drinks[playerId] ?? DrinkType.none;
    });
  }

  void _save() {
    final scoreA = _scoreA;
    final scoreB = _scoreB;
    if (!_canSave || scoreA == null || scoreB == null) return;

    final updated = widget.match.copyWith(
      date: _dateTime,
      playerAId: _playerAId,
      playerBId: _playerBId,
      scoreA: scoreA,
      scoreB: scoreB,
      winnerId: scoreA > scoreB ? _playerAId : _playerBId,
      drinks: {
        _playerAId: _drinkA,
        _playerBId: _drinkB,
      },
    );

    Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) {
    final validationText = _validationText;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Spiel nachbearbeiten"),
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
                    "Wer hat gespielt?",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey("edit-match-a-$_playerAId"),
                    initialValue: _playerAId,
                    decoration: const InputDecoration(
                      labelText: "Spieler:in A",
                      border: OutlineInputBorder(),
                    ),
                    items: _availablePlayers
                        .map(
                          (player) => DropdownMenuItem<String>(
                            value: player.id,
                            child: Text(player.name),
                          ),
                        )
                        .toList(),
                    onChanged: _updatePlayerA,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey("edit-match-b-$_playerBId"),
                    initialValue: _playerBId,
                    decoration: const InputDecoration(
                      labelText: "Spieler:in B",
                      border: OutlineInputBorder(),
                    ),
                    items: _availablePlayers
                        .map(
                          (player) => DropdownMenuItem<String>(
                            value: player.id,
                            child: Text(player.name),
                          ),
                        )
                        .toList(),
                    onChanged: _updatePlayerB,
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
                    "Score korrigieren",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _scoreAController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: "Score A",
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _scoreBController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: "Score B",
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (validationText != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      validationText,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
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
                    "Datum & Uhrzeit",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _fmtDate(_dateTime),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_month_rounded),
                          label: const Text("Datum"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: _pickTime,
                          icon: const Icon(Icons.schedule_rounded),
                          label: const Text("Uhrzeit"),
                        ),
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
                    "Drinks nachtragen",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _drinkRowForEdit(
                    _playerOrUnknown(_availablePlayers, _playerAId).name,
                    _drinkA,
                    (value) => setState(() => _drinkA = value),
                  ),
                  const SizedBox(height: 12),
                  _drinkRowForEdit(
                    _playerOrUnknown(_availablePlayers, _playerBId).name,
                    _drinkB,
                    (value) => setState(() => _drinkB = value),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                "Hinweis: Das Rally-Log bleibt bei der Nachbearbeitung erstmal unverändert. Wenn der alte Zettel Quatsch erzählt, sieht man das hier noch.",
                style: TextStyle(color: Colors.white.withAlpha(190)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _canSave ? _save : null,
            icon: const Icon(Icons.save_rounded),
            label: const Text("Änderungen speichern"),
          ),
        ],
      ),
    );
  }

  Widget _drinkRowForEdit(
    String name,
    DrinkType current,
    ValueChanged<DrinkType> onChanged,
  ) {
    return Row(
      children: [
        Expanded(child: Text(name)),
        const SizedBox(width: 12),
        SegmentedButton<DrinkType>(
          segments: const [
            ButtonSegment(
              value: DrinkType.none,
              label: Text("Nix"),
              icon: Icon(Icons.block_rounded),
            ),
            ButtonSegment(
              value: DrinkType.bier,
              label: Text("Bier"),
              icon: Icon(Icons.sports_bar_rounded),
            ),
            ButtonSegment(
              value: DrinkType.pastis,
              label: Text("Pastis"),
              icon: Icon(Icons.local_bar_rounded),
            ),
          ],
          selected: {current},
          onSelectionChanged: (set) => onChanged(set.first),
        ),
      ],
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
    final performance = _buildPlayerPerformanceStats(player, matches);
    final playerMatches = _sortedMatches(
      matches
          .where(
            (match) => match.playerAId == playerId || match.playerBId == playerId,
          )
          .toList(),
    );

    final headToHeads = <String, _HeadToHeadStats>{};
    final drinks = _PlayerDrinkStats();

    for (final match in playerMatches) {
      final opponentId = match.playerAId == playerId ? match.playerBId : match.playerAId;
      final opponent = _playerOrUnknown(players, opponentId);
      final stats = headToHeads.putIfAbsent(
        opponentId,
        () => _HeadToHeadStats(opponent: opponent),
      );
      final pointsFor = _pointsForPlayer(match, playerId);
      final pointsAgainst = _pointsAgainstPlayer(match, playerId);
      stats.played++;
      stats.pointsFor += pointsFor;
      stats.pointsAgainst += pointsAgainst;
      if (_didPlayerWin(match, playerId)) {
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
        actions: [
          IconButton(
            tooltip: "Profil kopieren",
            onPressed: () => _copyTextToClipboard(
              context,
              text: _buildPlayerShareText(
                playerId: playerId,
                players: players,
                matches: matches,
              ),
              successMessage:
                  "Spieler:innen-Profil in die Zwischenablage gejagt.",
            ),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ],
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
                        value: "${performance.played}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.emoji_events_rounded,
                        label: "Siege",
                        value: "${performance.wins}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.flag_outlined,
                        label: "Niederlagen",
                        value: "${performance.losses}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.percent_rounded,
                        label: "Quote",
                        value: "${(performance.winRate * 100).toStringAsFixed(0)}%",
                      ),
                      _statPill(
                        context,
                        icon: Icons.compare_arrows_rounded,
                        label: "Punkte",
                        value: _formatSignedInt(performance.pointDiff),
                      ),
                      _statPill(
                        context,
                        icon: Icons.bolt_rounded,
                        label: "Serie",
                        value: _streakLabel(performance.currentStreak, compact: true),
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
                    "Serien & Aktivität",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _statPill(
                        context,
                        icon: Icons.timeline_rounded,
                        label: "Aktuell",
                        value: _streakLabel(performance.currentStreak, compact: true),
                      ),
                      _statPill(
                        context,
                        icon: Icons.trending_up_rounded,
                        label: "Beste Siegesserie",
                        value: "${performance.bestWinStreak}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.trending_down_rounded,
                        label: "Härteste Durststrecke",
                        value: "${performance.bestLossStreak}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.sentiment_very_satisfied_rounded,
                        label: "Fannys verteilt",
                        value: "${performance.fannyWins}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.sentiment_dissatisfied_rounded,
                        label: "Fannys kassiert",
                        value: "${performance.fannyLosses}",
                      ),
                      _statPill(
                        context,
                        icon: Icons.local_fire_department_rounded,
                        label: "30 Tage",
                        value: "${performance.matchesLast30Days} Spiele",
                      ),
                    ],
                  ),
                  if (performance.firstMatchAt != null ||
                      performance.lastMatchAt != null) ...[
                    const SizedBox(height: 14),
                    if (performance.firstMatchAt != null)
                      Text(
                        "Erstes protokolliertes Spiel: ${_fmtDate(performance.firstMatchAt!)}",
                        style: TextStyle(color: Colors.white.withAlpha(190)),
                      ),
                    if (performance.lastMatchAt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        "Letzter protokollierter Wurf: ${_fmtDate(performance.lastMatchAt!)}",
                        style: TextStyle(color: Colors.white.withAlpha(190)),
                      ),
                    ],
                  ],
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
                      " • Punkte ${_formatSignedInt(favoriteOpponent.pointDiff)}"
                      " • Fannys ${favoriteOpponent.fannyWins}:${favoriteOpponent.fannyLosses}"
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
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
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "${duel.played} Spiele • Punkte ${_formatSignedInt(duel.pointDiff)} • Fannys ${duel.fannyWins}:${duel.fannyLosses}"
                                  "${duel.lastMatchAt != null ? " • letztes Duell ${_fmtDate(duel.lastMatchAt!)}" : ""}",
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
  int pointsFor = 0;
  int pointsAgainst = 0;
  int fannyWins = 0;
  int fannyLosses = 0;
  DateTime? lastMatchAt;
  MatchRecord? lastMatch;

  _HeadToHeadStats({required this.opponent});

  int get pointDiff => pointsFor - pointsAgainst;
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
