part of '../main.dart';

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
      short: "Drei pro Team. Teamwork oder Chaos - beides ist Tradition.",
      details:
          "Typisch: 3v3 mit je 2 Kugeln pro Person. Rollen verteilen (Leger/Schießer/Mix) macht plötzlich Sinn.",
    ),
    _WikiEntry(
      term: "Cochonnet (Schweinchen)",
      short: "Das kleine Ziel. Alle tun so, als wäre es unschuldig.",
      details:
          "Das Cochonnet ist die kleine Holzkugel (oder Kunststoff), auf die gelegt/geschossen wird. Ohne Schweinchen kein Spiel - ohne Streit auch nicht.",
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
          "Ein Biberon liegt quasi am Cochonnet. Gegnerische Optionen: perfektes Schießen - oder sehr kreative Ausreden.",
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
          "Eine Aufnahme endet, wenn beide Teams alle Kugeln geworfen haben. Danach werden Punkte gezählt - und Geschichten erfunden.",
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
