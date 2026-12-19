import '../widget/scena_destinazione.dart';
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../servizi/stagioni.dart';
import 'lega.dart';
import 'tornei_online.dart';
import 'online.dart' show SchermataClassifica, SchermataTorneo;
import 'stagione.dart';
import '../servizi/lingua.dart';

class SchermataCompetizioni extends StatelessWidget {
  final Gioco gioco;
  const SchermataCompetizioni({super.key, required this.gioco});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kInchiostro,
    body: Cosmo(scena: 'torneo', luce: kOro, lettura: true, sfondoAnimato: false, child: SafeArea(child: Column(children: [
      TestataScena(arte: 'anfiteatro', child: Row(children: [
        IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded)),
        Expanded(child: Semantics(header: true, child: Text(tr('Competizioni'), style: serif(23)))),
        const Padding(padding: EdgeInsets.only(right: 16),
          child: Icon(Icons.emoji_events_outlined, size: 20, color: kOroChiaro)),
      ])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 24), children: [
        TorneiOnline(gioco: gioco, esplora: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => SchermataTorneo(gioco: gioco)))),
        const SizedBox(height: 14),
        CartaDestinazione(titolo: tr('Lega settimanale'), descrizione: tr('Ogni enigma contribuisce alla tua corsa verso il podio.'),
          arte: kImgArte('trofei'), icona: Icons.military_tech_rounded,
          accento: kCiano, azione: tr('La tua lega'),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => SchermataLega(gioco: gioco)))),
        const SizedBox(height: 14),
        CartaDestinazione(titolo: tr('Stagione {numero}', {'numero': Stagioni.numero()}), descrizione: tr('Segui i tuoi progressi e ritira le ricompense sbloccate.'),
          arte: kImgArte('orizzonte'), icona: Icons.auto_stories_rounded,
          accento: const Color(0xFFFFAD87), azione: tr('Percorso stagionale'),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => SchermataStagione(gioco: gioco)))),
        const SizedBox(height: 14),
        CartaDestinazione(titolo: tr('Classifiche'), descrizione: tr('Confronta il tuo punteggio nei duelli con quello degli altri giocatori.'),
          arte: kImgArte('anfiteatro'), icona: Icons.leaderboard_rounded,
          accento: const Color(0xFFC9AEFF), azione: tr('Guarda le posizioni'),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => SchermataClassifica(gioco: gioco)))),
      ])),
    ]))),
  );
}
