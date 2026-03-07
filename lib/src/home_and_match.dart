part of '../main.dart';

/// =====================
/// HOME TAB
/// =====================
class HomeTab extends StatelessWidget {
  final String seasonName;
  final List<Player> players;
  final List<MatchRecord> matches;
  final int targetScore;
  final bool showIntro;
  final VoidCallback onStartMatch;
  final VoidCallback onDismissIntro;
  final VoidCallback onOpenSettings;
  final ValueChanged<MatchRecord> onOpenMatch;

  const HomeTab({
    super.key,
    required this.seasonName,
    required this.players,
    required this.matches,
    required this.targetScore,
    required this.showIntro,
    required this.onStartMatch,
    required this.onDismissIntro,
    required this.onOpenSettings,
    required this.onOpenMatch,
  });

  @override
  Widget build(BuildContext context) {
    final totalMatches = matches.length;
    final uniquePlayers = players.length;
    final ranking = _buildLeaderboardStats(players, matches)
        .where((entry) => entry.played > 0)
        .toList();
    final leader = ranking.isEmpty ? null : ranking.first;
    final mostActive = ranking.isEmpty
        ? null
        : ranking.reduce((best, current) {
            if (current.played != best.played) {
              return current.played > best.played ? current : best;
            }
            final bestLast = best.lastMatchAt;
            final currentLast = current.lastMatchAt;
            if (bestLast == null) return current;
            if (currentLast == null) return best;
            return currentLast.isAfter(bestLast) ? current : best;
          });
    final latestMatch = matches.isEmpty ? null : _sortedMatches(matches).first;
    final totalPoints = matches.fold<int>(
      0,
      (sum, match) => sum + match.scoreA + match.scoreB,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (showIntro) ...[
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
                          "Willkommen im Wurfkollektiv",
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: "Hinweis schließen",
                        onPressed: onDismissIntro,
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Hier läuft alles offline-first: Spiele eintragen, Saisons als Bündnisse filtern, Tabellen checken und bei Bedarf Backups ziehen. Kein Cloud-Gehabe, kein Plattformmurks.",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _homeInfoPill(
                        context,
                        icon: Icons.flag_rounded,
                        label: "Ziel",
                        value: "$targetScore Punkte",
                      ),
                      _homeInfoPill(
                        context,
                        icon: Icons.group_work_rounded,
                        label: "Saison",
                        value: seasonName,
                      ),
                      _homeInfoPill(
                        context,
                        icon: Icons.file_copy_rounded,
                        label: "Backups",
                        value: "unter Einstellungen",
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Auf Schweine Werfen",
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text("Saison: $seasonName"),
                      const SizedBox(height: 4),
                      Text(
                        "$totalMatches Spiele • $uniquePlayers Spieler:innen • Ziel: $targetScore",
                      ),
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
                Text(
                  "Lagebericht",
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _homeInfoPill(
                      context,
                      icon: Icons.sports_handball_rounded,
                      label: "Spiele",
                      value: "$totalMatches",
                    ),
                    _homeInfoPill(
                      context,
                      icon: Icons.groups_rounded,
                      label: "Spieler:innen",
                      value: "$uniquePlayers",
                    ),
                    _homeInfoPill(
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
                    "Vorne dabei: ${leader.player.name} mit ${leader.wins} Siegen und ${_formatSignedInt(leader.pointDiff)} Punkten.",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                ],
                if (mostActive != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    "Gerade am fleißigsten auf dem Platz: ${mostActive.player.name} (${mostActive.played} Spiele).",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                ],
                if (latestMatch != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    "Letzter protokollierter Wurf: ${_fmtDate(latestMatch.date)}",
                    style: TextStyle(color: Colors.white.withAlpha(190)),
                  ),
                ],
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
                Text(
                  "Schnellaktionen",
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: onStartMatch,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text("Neues Spiel"),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _copyTextToClipboard(
                        context,
                        text: _buildLeaderboardShareText(
                          seasonName: seasonName,
                          players: players,
                          matches: matches,
                        ),
                        successMessage:
                            "Ewige Tabelle in die Zwischenablage gejagt.",
                      ),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text("Tabelle kopieren"),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: onOpenSettings,
                      icon: const Icon(Icons.settings_rounded),
                      label: const Text("Einstellungen"),
                    ),
                  ],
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
                Text(
                  "Letzte Spiele",
                  style: Theme.of(context).textTheme.titleLarge,
                ),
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
                                  Text(
                                    "${m.scoreA}:${m.scoreB}",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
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

  Widget _homeInfoPill(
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
                      hintText:
                          _isOverallEdit ? "z. B. Gesamt" : "z. B. Erik + Maxi",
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
                  Text(
                    "Spieler:innen wählen",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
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
                    Text(
                      "Spieler:innen hinzufügen",
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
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

  bool finished = false;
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
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(1),
                child: const Text("+1"),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(2),
                child: const Text("+2"),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(3),
                child: const Text("+3"),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: const Text("Abbrechen"),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || delta == null) return;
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
    final changed = (scoreA != 0 || scoreB != 0 || rallyLog.isNotEmpty);
    if (!changed) return true;
    if (!widget.confirmBeforeDiscard) return true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Match abbrechen?"),
        content: const Text("Das Spiel wird nicht gespeichert."),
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
                        Icon(
                          Icons.emoji_events_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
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
                        Icon(
                          Icons.notes_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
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
                  Text(
                    "Was wurde getrunken?",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  _drinkRow(widget.a.name, aDrink, (v) => setState(() => aDrink = v)),
                  const SizedBox(height: 12),
                  _drinkRow(widget.b.name, bDrink, (v) => setState(() => bDrink = v)),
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
