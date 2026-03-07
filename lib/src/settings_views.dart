part of '../main.dart';

class AppSettingsScreen extends StatefulWidget {
  final AppSettingsData initialSettings;
  final AppSettingsData Function() getCurrentSettings;
  final Future<void> Function(AppSettingsData settings) onUpdateSettings;
  final Future<void> Function() onOpenDataTransfer;
  final Future<void> Function() onResetLocalData;
  final Future<void> Function() onOpenPlayersManagement;
  final Future<void> Function() onOpenSeasonsManagement;
  final Future<void> Function() onShowHomeIntroAgain;

  const AppSettingsScreen({
    super.key,
    required this.initialSettings,
    required this.getCurrentSettings,
    required this.onUpdateSettings,
    required this.onOpenDataTransfer,
    required this.onResetLocalData,
    required this.onOpenPlayersManagement,
    required this.onOpenSeasonsManagement,
    required this.onShowHomeIntroAgain,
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
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.waving_hand_rounded),
                    title: const Text("Home-Intro nochmal anzeigen"),
                    subtitle: const Text(
                      "Blendet den kurzen Einstieg auf Home wieder ein, falls das Kollektiv nochmal Orientierung braucht.",
                    ),
                    trailing: const Icon(Icons.refresh_rounded),
                    onTap: () async {
                      await widget.onShowHomeIntroAgain();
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
                  Text("Export", style: Theme.of(context).textTheme.titleLarge),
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
                  Text("Import", style: Theme.of(context).textTheme.titleLarge),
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
          final ranking = _buildLeaderboardStats(summary.players, summary.matches)
              .where((entry) => entry.played > 0)
              .toList();
          final dominant = ranking.isEmpty ? null : ranking.first;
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
          final totalPoints = summary.matches.fold<int>(
            0,
            (sum, match) => sum + match.scoreA + match.scoreB,
          );
          final lastMatchAt = summary.matches.isEmpty
              ? null
              : _sortedMatches(summary.matches).first.date;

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
                      "${summary.matches.length} Spiele • ${summary.players.length} Spieler:innen • $totalPoints Punkte",
                    ),
                    const SizedBox(height: 6),
                    Text(
                      participantNames,
                      style: TextStyle(color: Colors.white.withAlpha(190)),
                    ),
                    if (dominant != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        "Vorne dabei: ${dominant.player.name} mit ${dominant.wins} Siegen und ${_formatSignedInt(dominant.pointDiff)} Punkten.",
                        style: TextStyle(color: Colors.white.withAlpha(170)),
                      ),
                    ],
                    if (mostActive != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        "Am häufigsten auf dem Platz: ${mostActive.player.name} (${mostActive.played} Spiele).",
                        style: TextStyle(color: Colors.white.withAlpha(170)),
                      ),
                    ],
                    if (lastMatchAt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        "Letzter Wurf in diesem Bündnis: ${_fmtDate(lastMatchAt)}",
                        style: TextStyle(color: Colors.white.withAlpha(170)),
                      ),
                    ],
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
