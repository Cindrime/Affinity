import 'package:flutter/material.dart';
import '../schermate/modalita_hub.dart' show EvidenzaSettimana, evidenziaCarta;
import '../schermate/sblocco_classificata.dart' show OrbeInFormazione;
import '../servizi/aspetto_remoto.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../servizi/tema_festa.dart';
import '../tema.dart';
import 'scritta_stile.dart';
import 'sigillo_stellare.dart';

/// I tre ingressi condividono le illustrazioni stagionali e lo stato di
/// evoluzione con l'orbe di gioco. Le scritte grandi passano accanto al sigillo.
class AccessiModalita extends StatelessWidget {
  final Gioco gioco;
  final VoidCallback onSolo, onParty, onCompetizioni;
  const AccessiModalita(
      {super.key,
      required this.gioco,
      required this.onSolo,
      required this.onParty,
      required this.onCompetizioni});

  @override
  Widget build(BuildContext context) => EvidenzaSettimana(
        gioco: gioco,
        builder: (scelta) => LayoutBuilder(builder: (context, spazio) {
          final iniziale = gioco.percorsoBloccato;
          final evoluta = gioco.vittorieClassiche >= 10 &&
              gioco.scenaClassificataInAttesa == null;
          final inLista = spazio.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(16) > 19;
          void avviso() => ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(Gioco.avvisoPercorsoSolo)));

          Widget accesso(int gruppo, String id, String titolo, String sotto,
              String scena, Emblema segno, Color colore, VoidCallback apri) {
            final bloccato = iniziale && id != 'solo';
            final nome = Scritte.t('home.$id', titolo);
            final dettaglio = Scritte.t('home.$id.sotto', sotto);
            final blocco = bloccato
                ? Scritte.t('home.bloccata', tr('Dopo il Solo'))
                : null;
            final medaglia = SizedBox.square(
                dimension: inLista ? 50 : 60,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                        child: FittedBox(
                            child: SizedBox.square(
                                dimension: 76,
                                child: OrbeInFormazione(
                                    tempo: null,
                                    gruppo: gruppo,
                                    evoluta: evoluta,
                                    scena: scena,
                                    segno: segno,
                                    colore: colore,
                                    medaglione: TemaFesta.medaglione(id))))),
                    if (bloccato)
                      const Positioned(
                          bottom: 0,
                          child: DecoratedBox(
                              decoration: BoxDecoration(
                                  color: kInchiostro, shape: BoxShape.circle),
                              child: Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.lock_outline_rounded,
                                      size: 15, color: kOroChiaro)))),
                  ],
                ));
            final intestazione = ScrittaStile(nome,
                chiave: 'home.$id',
                style: serif(inLista ? 18 : 16, spacing: 0));
            final testo = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: inLista
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                if (inLista)
                  intestazione
                else
                  FittedBox(fit: BoxFit.scaleDown, child: intestazione),
                const SizedBox(height: 3),
                ParoleIntere(dettaglio,
                    allineamento: inLista ? TextAlign.start : TextAlign.center,
                    stile: TextStyle(
                        color: bloccato ? kOroChiaro : kSmorto,
                        fontSize: 13,
                        height: 1.24)),
              ],
            );
            final azione = bloccato ? avviso : apri;
            return evidenziaCarta(
              bloccato ? null : scelta,
              id,
              Semantics(
                button: true,
                label: [nome, dettaglio, if (blocco != null) blocco].join('. '),
                excludeSemantics: true,
                onTap: azione,
                child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: azione,
                      borderRadius: BorderRadius.circular(20),
                      highlightColor: colore.withValues(alpha: .12),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 6, horizontal: 4),
                          child: inLista
                              ? Row(children: [
                                  medaglia,
                                  const SizedBox(width: 14),
                                  Expanded(child: testo),
                                  if (!bloccato)
                                    Icon(Icons.chevron_right_rounded,
                                        color: colore),
                                ])
                              : Column(children: [
                                  medaglia,
                                  const SizedBox(height: 6),
                                  testo
                                ])),
                    )),
              ),
            );
          }

          final ingressi = [
            accesso(0, 'competizioni', tr('Competizioni'), tr('Tornei e leghe'),
                'anfiteatro', Emblema.arena, kOroChiaro, onCompetizioni),
            accesso(
                1,
                'solo',
                tr('Solo Mode'),
                iniziale ? tr('Percorso iniziale') : tr('Catalogo'),
                'atlante',
                Emblema.atlante,
                kViola,
                onSolo),
            accesso(2, 'party', tr('Party Mode'), tr('Con gli amici'),
                'lanterne', Emblema.festa, const Color(0xFFFF9ACD), onParty),
          ];
          // Un unico fondo per dare contrasto ai sottotitoli anche sui
          // temi molto luminosi. Restano attive le intere aree di tocco.
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  inLista ? const Color(0xCD0D1028) : const Color(0x480D1028),
                  const Color(0xE410122B),
                ],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: inLista ? 8 : 0, vertical: 3),
              child: inLista
                  ? Column(children: ingressi)
                  : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (final ingresso in ingressi) Expanded(child: ingresso)
                    ]),
            ),
          );
        }),
      );
}
