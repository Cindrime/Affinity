import 'online.dart' show SchermataTorneo;
import '../widget/scena_destinazione.dart';
import 'package:flutter/material.dart';
import '../servizi/grafica_nuova.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import 'amici.dart';
import 'club.dart';
import 'modalita.dart' show SchermataDuello;
import 'party.dart';
import 'stanze.dart';
import '../servizi/lingua.dart';

class SchermataPartyHub extends StatelessWidget {
  final Gioco gioco;
  const SchermataPartyHub({super.key, required this.gioco});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kInchiostro,
    body: Cosmo(scena: 'party', accento: const Color(0xFFFA87D4), lettura: true, child: SafeArea(child: Column(children: [
      TestataScena(arte: 'lanterne', child: Row(children: [
        IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded)),
        Expanded(child: Semantics(header: true, child: Text(tr('Party Mode'), style: serif(23)))),
      ])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), children: [
        _SceltaParty(titolo: tr('Un telefono sul tavolo'), dettaglio: tr('Scegli giocatori e round'),
          scena: 'party', icona: Icons.groups_rounded, tinta: const Color(0xFFFF9ACD),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataParty(gioco: gioco)))),
        const SizedBox(height: 12),
        _SceltaParty(titolo: tr('Ognuno dal suo telefono'), dettaglio: gioco.account.registrato || !gioco.account.ospitiSpenti
            ? tr('Crea stanza o entra con codice')
            : tr('Accedi per creare una stanza o entrare con un codice.'),
          modalita: "${tr('2 contro 2')}   ·   ${tr('Battaglia')}",
          scena: 'classica', icona: Icons.public_rounded, tinta: kCiano,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataStanze(gioco: gioco)))),
        const SizedBox(height: 16),
        CartaDestinazione(titolo: tr('Sfida tra amici'), descrizione: tr('Un enigma in diretta, uno contro uno.'),
          arte: kImgArte('carte'), accento: const Color(0xFFC8ACFF), icona: Icons.sports_kabaddi_rounded,
          azione: tr('Crea la sfida'),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => SchermataDuello(gioco: gioco, amichevole: true)))),
        const SizedBox(height: 12),
        CartaDestinazione(titolo: tr('Torneo tra amici'), descrizione: tr('Un torneo privato con codice, a punteggio o a eliminazione. Ingresso gratuito, senza montepremi.'),
          arte: kImgArte('anfiteatro'), icona: Icons.emoji_events_outlined,
          azione: tr('Apri i tornei Party'),
          onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => SchermataTorneo(gioco: gioco, soloParty: true)))),
        const SizedBox(height: 18),
        Wrap(spacing: 10, runSpacing: 10, children: [
          OutlinedButton.icon(icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(tr('Amici e inviti')),
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => SchermataAmici(gioco: gioco)))),
          OutlinedButton.icon(icon: const Icon(Icons.shield_moon_rounded),
            label: Text(tr('Il tuo club')),
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => SchermataClub(gioco: gioco)))),
        ]),
      ])),
    ]))),
  );
}

class _SceltaParty extends StatelessWidget {
  final String titolo, dettaglio, scena;
  final String? modalita;
  final IconData icona;
  final Color tinta;
  final VoidCallback onTap;
  const _SceltaParty({this.modalita, required this.titolo, required this.dettaglio, required this.scena,
    required this.icona, required this.tinta, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    clipBehavior: Clip.antiAlias, borderRadius: BorderRadius.circular(20), child: Ink(
      decoration: BoxDecoration(border: Border.all(color: tinta.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(20),
        image: DecorationImage(image: AssetImage(GraficaNuova.banner(scena)), fit: BoxFit.cover, alignment: Alignment.centerRight)),
      child: Semantics(button: true, child: InkWell(onTap: onTap, child: Container(
        constraints: const BoxConstraints(minHeight: 102),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.centerLeft, end: Alignment.centerRight,
          stops: const [0, .5, .76, 1],
          colors: [Color.lerp(kInchiostro, tinta, .14)!, const Color(0xCC13162D),
            const Color(0x8813162D), const Color(0x1513162D)])),
        child: Row(children: [
          if (MediaQuery.sizeOf(context).width >= 375 && MediaQuery.textScalerOf(context).scale(14) <= 18) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(shape: BoxShape.circle, color: tinta.withAlpha(24),
                border: Border.all(color: tinta.withAlpha(135))),
              child: Icon(icona, color: tinta, size: 23),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titolo, style: serif(20, color: kOroChiaro, spacing: .015)
                .copyWith(shadows: const [Shadow(color: Colors.black, blurRadius: 4)])),
            if (modalita != null) ...[
              const SizedBox(height: 4),
              Text(modalita!, style: TextStyle(color: tinta, fontSize: 13, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 4), Text(dettaglio, style: const TextStyle(color: kTesto,
                shadows: [Shadow(color: Colors.black, blurRadius: 4)])),
          ])), DecoratedBox(
            decoration: const BoxDecoration(color: Color(0xC611142E), shape: BoxShape.circle),
            child: Icon(Icons.chevron_right, color: tinta),
          ),
        ]))))));
}
