import '../widget/carta_daily.dart';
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
import 'avventura.dart' show SchermataAvventura;
import 'archivio_daily.dart';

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
    if (_inAttesa || g.percorsoBloccato) return;
    setState(() => _inAttesa = true);
    try {
      await _apriDaily();
    } on StateError {
      if (mounted && ModalRoute.isCurrentOf(context) == true) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr('Daily non disponibile in questo momento. Riprova tra poco.'))));
    } finally {
      if (mounted) setState(() => _inAttesa = false);
    }
  }

  Future<void> _apriDaily() async {
    final enigma = await g.dailyDiOggi();
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    if (g.progressi.dailyFatta(g.oggiDaily)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(CartaDaily.avvisoCompletamento(g.progressi.serieDaily))));
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(gioco: g, enigma: enigma, modo: Modo.daily, titolo: g.titoloDaily,
        unoSolo: true, etichettaUscita: tr('Modalità')),
    ));
    // Daily finita: il tasto «Home» della fine partita porta davvero alla Home (prima restava qui, 18/12/2026)
    if (mounted && g.progressi.dailyFatta(g.oggiDaily)) Navigator.of(context).popUntil((r) => r.isFirst);

  }


  @override
  Widget build(BuildContext context) {
    final iniziale = g.percorsoBloccato;
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'atlante', child: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(12, 4, 12, 0), child: TestataScena(arte: 'atlante', child: Row(children: [
          IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: kOroChiaro)),
          Expanded(child: Semantics(header: true, child: Text(tr('Modalità'), style: serif(23, color: kOroTitolo)))),
        ]))),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 28), children: [
          AccessiModalita(gioco: g, onSolo: _solo,
            onCompetizioni: () => _apri(SchermataCompetizioni(gioco: g)),
            onParty: () => _apri(SchermataPartyHub(gioco: g))),
          const SizedBox(height: 12),
          CartaDaily(gioco: g, inAttesa: _inAttesa, apri: _daily),
          const SizedBox(height: 12),
          CartaDestinazione(titolo: tr('Storie'), descrizione: tr('Casi da risolvere e mondi da esplorare'),
            arte: kImgArte('carta_detective'), icona: Icons.auto_stories_rounded, azione: tr('Apri Storie'),
            onTap: () => _apri(SchermataStorie(gioco: g))),
          const SizedBox(height: 12),
          if (SchermataMinigiochi.disponibili.isNotEmpty) ...[
            CartaDestinazione(titolo: tr('Minigiochi'), descrizione: iniziale ? Gioco.avvisoPercorsoSolo : tr('Sfide brevi, legami inattesi'),
              arte: kImgArte('carte'), icona: Icons.sports_esports_rounded,
              accento: kCiano, azione: iniziale ? tr('Dopo il Solo') : tr('Scegli un minigioco'),
              onTap: iniziale ? null : () => _apri(SchermataMinigiochi(gioco: g))),
            const SizedBox(height: 12),
          ],
          CartaDestinazione(titolo: tr('La Cittadella'), descrizione: iniziale ? Gioco.avvisoPercorsoSolo : tr('Cinque stelle sulla via del castello'),
            arte: kImgArte('cittadella'), icona: Icons.castle_rounded, azione: tr('Inizia il viaggio'),
            onTap: iniziale ? null : () => _apri(SchermataAvventura(gioco: g))),
          const SizedBox(height: 12),
          Pannello(padding: EdgeInsets.zero, child: Column(children: [
            ListTile(leading: const MedaglioneCeleste(icona: Icons.style_rounded), title: Text(tr('Altri modi di giocare'), style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(tr('Lampo, Infinito, allenamento e altro'), style: const TextStyle(color: Color(0xFFC5CCE6))),
              trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFFFDFA0)),
              enabled: !iniziale, onTap: () => _apri(SchermataModalita(gioco: g))),
            const Divider(height: 1, color: Color(0x33E1C287)),
            ListTile(leading: const MedaglioneCeleste(icona: Icons.history_rounded), title: Text(tr('Archivio Daily'), style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(tr('Recupera le sfide passate'), style: const TextStyle(color: Color(0xFFC5CCE6))),
              trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFFFFDFA0)),
              enabled: !iniziale, onTap: () => _apri(SchermataArchivioDaily(gioco: g))),
          ])),
        ])),
      ]))),
    );
  }
}
