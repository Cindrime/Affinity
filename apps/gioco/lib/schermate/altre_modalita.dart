import 'espansioni.dart' show SchermataStorie;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/scena_destinazione.dart';
import 'minigiochi.dart';
import 'partita.dart';
import '../servizi/lingua.dart';

/// Accesso pulito alle attività brevi: Daily e minigiochi.
class SchermataAltreModalita extends StatefulWidget {
  final Gioco gioco;
  const SchermataAltreModalita({super.key, required this.gioco});
  @override
  State<SchermataAltreModalita> createState() => _SchermataAltreModalitaState();
}

class _SchermataAltreModalitaState extends State<SchermataAltreModalita> {
  Gioco get g => widget.gioco;

  bool _inAttesa = false;

  Future<void> _daily() async {
    if (_inAttesa) return;
    setState(() => _inAttesa = true);
    try {
      await _apriDaily();
    } on StateError {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr('Daily non disponibile in questo momento. Riprova tra poco.'))));
    } finally {
      if (mounted) setState(() => _inAttesa = false);
    }
  }

  Future<void> _apriDaily() async {
    final enigma = await g.dailyDiOggi();
    if (!mounted) return;
    if (g.progressi.dailyFatta(g.oggiDaily)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('La Daily di oggi è già completata.'))));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(gioco: g, enigma: enigma, modo: Modo.daily, titolo: g.titoloDaily),
    ));
    // Daily finita: il tasto «Home» della fine partita porta davvero alla Home (prima restava qui, 18/12/2026)
    if (mounted && g.progressi.dailyFatta(g.oggiDaily)) Navigator.of(context).popUntil((r) => r.isFirst);

  }


  @override
  Widget build(BuildContext context) {
    final iniziale = g.percorsoBloccato;
    final completata = g.progressi.dailyFatta(g.oggiDaily);
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'atlante', child: SafeArea(child: Column(children: [
        TestataScena(arte: 'atlante', child: Row(children: [
          IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: kOroChiaro)),
          Expanded(child: Text(tr('Altre modalità'), style: serif(23, color: kOroTitolo))),
        ])),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), children: [
          CartaDestinazione(titolo: tr('Daily'), principale: true,
            descrizione: iniziale ? Gioco.avvisoPercorsoSolo : completata ? tr('La parola di oggi è completata. Un nuovo enigma ti aspetta domani.') : tr('Una parola al giorno, lo stesso enigma per tutta la community.{testo}', {'testo': g.temaDaily == null ? '' : tr('\nQuesta settimana: {temaDaily}.', {'temaDaily': g.temaDaily})}),
            arte: kImgArte('orizzonte'), icona: Icons.wb_twilight_rounded,
            azione: _inAttesa ? tr('Caricamento…') : iniziale ? tr('Dopo il Solo') : completata ? tr('Completata') : tr('Gioca il Daily'),
            onTap: iniziale || completata || _inAttesa ? null : _daily),
          const SizedBox(height: 16),
          CartaDestinazione(titolo: tr('Storie'), descrizione: tr('Detective, Avventura e la tua biblioteca di espansioni.'),
            arte: kImgArte('atlante'), icona: Icons.auto_stories_rounded, azione: tr('Apri Storie'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataStorie(gioco: g)))),
          const SizedBox(height: 16),
          CartaDestinazione(titolo: tr('Minigiochi'), descrizione: iniziale ? Gioco.avvisoPercorsoSolo : tr('Catena, Intruso, Ponte, Ordina e Svela. Scegli la tua prossima sfida.'),
            arte: kImgArte('neurale'), icona: Icons.sports_esports_rounded,
            accento: kCiano, azione: iniziale ? tr('Dopo il Solo') : tr('Scegli un minigioco'),
            onTap: iniziale ? null : () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => SchermataMinigiochi(gioco: g)))),
        ])),
      ]))),
    );
  }
}
