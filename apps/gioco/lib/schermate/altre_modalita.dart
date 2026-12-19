import 'espansioni.dart' show SchermataStorie;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/scena_destinazione.dart';
import '../widget/accessi_modalita.dart';
import 'competizioni_hub.dart';
import 'modalita_hub.dart';
import 'party_hub.dart';
import 'minigiochi.dart';
import 'partita.dart';
import '../servizi/lingua.dart';

/// Destinazioni principali e accesso diretto alle attività brevi.
class SchermataAltreModalita extends StatefulWidget {
  final Gioco gioco;
  final Future<void> Function()? onSoloIniziale;
  const SchermataAltreModalita({super.key, required this.gioco, this.onSoloIniziale});
  @override
  State<SchermataAltreModalita> createState() => _SchermataAltreModalitaState();
}

class _SchermataAltreModalitaState extends State<SchermataAltreModalita> {
  Gioco get g => widget.gioco;

  bool _inAttesa = false;

  Future<void> _apri(Widget pagina) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => pagina));
    if (mounted) setState(() {});
  }

  Future<void> _solo() async {
    if (!g.percorsoBloccato) {
      return _apri(SchermataModalita(gioco: g, soloFocus: true));
    }
    // La Home gestisce anche il passaggio dal decimo enigma al primo duello.
    if (widget.onSoloIniziale case final inizia?) {
      await inizia();
      if (mounted) setState(() {});
      return;
    }
    // Se aperta fuori dalla Home, resta disponibile il prossimo enigma.
    final enigma = g.prossimoSolo;
    if (enigma == null) return;
    await _apri(SchermataPartita(gioco: g, enigma: enigma, modo: Modo.classic,
      classica: true, percorsoSolo: true, unoSolo: true,
      titolo: 'SOLO · ${g.soloRisolti + 1}/${g.catalogo.solo.length}'));
  }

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
          Expanded(child: Semantics(header: true, child: Text(tr('Modalità'), style: serif(23, color: kOroTitolo)))),
        ])),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), children: [
          AccessiModalita(gioco: g, onSolo: _solo,
            onCompetizioni: () => _apri(SchermataCompetizioni(gioco: g)),
            onParty: () => _apri(SchermataPartyHub(gioco: g))),
          const SizedBox(height: 12),
          CartaDestinazione(titolo: tr('Daily'), principale: true,
            descrizione: iniziale ? Gioco.avvisoPercorsoSolo : completata ? tr('La parola di oggi è completata. Un nuovo enigma ti aspetta domani.') : tr('Una parola al giorno, lo stesso enigma per tutta la community.{testo}', {'testo': g.temaDaily == null ? '' : tr('\nQuesta settimana: {temaDaily}.', {'temaDaily': g.temaDaily})}),
            arte: kImgArte('orizzonte'), icona: iniziale ? Icons.lock_outline_rounded
                : completata ? Icons.check_circle_rounded : Icons.wb_twilight_rounded,
            accento: completata && !iniziale ? const Color(0xFF8EE6B0) : kOro,
            sigillo: _inAttesa ? const SizedBox.square(dimension: 28,
                child: CircularProgressIndicator(color: kOroChiaro, strokeWidth: 2)) : null,
            azione: _inAttesa ? tr('Caricamento…') : iniziale ? tr('Dopo il Solo') : completata ? tr('Completata') : tr('Gioca il Daily'),
            onTap: iniziale || completata || _inAttesa ? null : _daily),
          const SizedBox(height: 16),
          CartaDestinazione(titolo: tr('Storie'), descrizione: tr('Detective, Avventura e la tua biblioteca di espansioni.'),
            arte: kImgArte('avventura'), icona: Icons.auto_stories_rounded, azione: tr('Apri Storie'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataStorie(gioco: g)))),
          const SizedBox(height: 16),
          CartaDestinazione(titolo: tr('Minigiochi'), descrizione: iniziale ? Gioco.avvisoPercorsoSolo : tr('Catena, Intruso, Ponte, Ordina e Svela. Scegli la tua prossima sfida.'),
            arte: kImgArte('lanterne'), icona: Icons.sports_esports_rounded,
            accento: kCiano, azione: iniziale ? tr('Dopo il Solo') : tr('Scegli un minigioco'),
            onTap: iniziale ? null : () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => SchermataMinigiochi(gioco: g)))),
        ])),
      ]))),
    );
  }
}
