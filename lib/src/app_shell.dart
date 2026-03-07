part of '../main.dart';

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

  Future<void> _dismissHomeIntro() async {
    if (widget.state.settings.homeIntroDismissed) return;
    await _updateSettings(
      widget.state.settings.copyWith(homeIntroDismissed: true),
    );
  }

  Future<void> _showHomeIntroAgain() async {
    await _updateSettings(
      widget.state.settings.copyWith(homeIntroDismissed: false),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Home-Intro wieder scharfgestellt. Einmal zurück auf Home."),
      ),
    );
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
        targetScore: widget.state.settings.targetScore,
        showIntro: !widget.state.settings.homeIntroDismissed,
        onStartMatch: _openNewMatch,
        onDismissIntro: () {
          _dismissHomeIntro();
        },
        onOpenSettings: _openSettings,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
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
          onEditMatch: _editMatch,
        ),
      ),
    );
  }

  Future<bool> _editMatch(MatchRecord match) async {
    final updated = await Navigator.of(context).push<MatchRecord>(
      MaterialPageRoute(
        builder: (_) => EditMatchScreen(
          match: match,
          players: widget.state.players,
        ),
      ),
    );

    if (updated == null) return false;

    setState(() {
      widget.state.matches = _sortedMatches(
        widget.state.matches
            .map((current) => current.id == updated.id ? updated : current)
            .toList(),
      );
    });
    await _persist();

    if (!mounted) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Spiel nachbearbeitet. Der Wurfzettel lügt jetzt weniger."),
      ),
    );
    return true;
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
          onShowHomeIntroAgain: _showHomeIntroAgain,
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
