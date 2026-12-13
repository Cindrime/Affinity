import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/orbi.dart';
import '../widget/tastiera.dart';
import '../servizi/lingua.dart';

// no-tr: inizio (enigma del tutorial, una versione per lingua: stessa parola per tutti)
const primoEnigma = Enigma(id: 'intro-spiaggia', parola: 'spiaggia', forme: [
  'spiaggia',
  'spiagge'
], indizi: [
  'Le mie impronte spariscono al passaggio delle onde.',
  'In estate mi copro di ombrelloni.',
  'Sono la distesa di sabbia sulla riva del mare.'
], lingue: {
  'en': {'accettate': ['beach', 'beaches', 'seashore'], 'indizi': [
    'My footprints vanish when the waves roll in.',
    'In summer I get covered in umbrellas.',
    'I am the stretch of sand along the edge of the sea.'
  ]},
  'es': {'accettate': ['playa', 'playas'], 'indizi': [
    'Mis huellas desaparecen cuando pasan las olas.',
    'En verano me cubro de sombrillas.',
    'Soy la franja de arena a la orilla del mar.'
  ]},
  'pt': {'accettate': ['praia', 'praias'], 'indizi': [
    'Minhas pegadas somem quando as ondas passam.',
    'No verão fico coberta de guarda-sóis.',
    'Sou a faixa de areia na beira do mar.'
  ]},
  'fr': {'accettate': ['plage', 'plages'], 'indizi': [
    'Mes empreintes disparaissent au passage des vagues.',
    'En été, je me couvre de parasols.',
    'Je suis l\'étendue de sable au bord de la mer.'
  ]},
  'de': {'accettate': ['strand', 'strände', 'sandstrand'], 'indizi': [
    'Meine Fußspuren verschwinden, wenn die Wellen kommen.',
    'Im Sommer bin ich voller Sonnenschirme.',
    'Ich bin der Sandstreifen am Ufer des Meeres.'
  ]},
});
// no-tr: fine

/// Una partita di prova usa la valutazione reale, senza accreditare premi per i replay.
class Allenamento extends StatefulWidget {
  final Gioco gioco;
  final Enigma enigma;
  final String titolo;
  final Future<void> Function(Enigma, String)? risolta;
  final VoidCallback esci;
  final Widget Function(BuildContext) azioni;
  const Allenamento(
      {super.key,
      required this.gioco,
      required this.enigma,
      required this.titolo,
      required this.esci, this.risolta,
      required this.azioni});
  @override
  State<Allenamento> createState() => _AllenamentoState();
}

class _AllenamentoState extends State<Allenamento> {
  late final partita = Partita(widget.enigma, widget.gioco.sasd);
  String parola = '', avviso = '';
  int indizio = 0;
  bool svelata = false;
  void invia() {
    if (parola.trim().isEmpty) return;
    final esito = partita.prova(parola.trim());
    if (esito.tipo == TipoEsito.risolto) widget.risolta?.call(widget.enigma, partita.tentativi.last.parola);
    setState(() {
      avviso = switch (esito.tipo) {
        TipoEsito.ripetuto => tr('Hai già provato questa parola.'),
        TipoEsito.sconosciuta =>
          tr('Questa parola manca dal dizionario. Provane un’altra.'),
        _ => '',
      };
      parola = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final fine = partita.risolta || svelata;
    final t = partita.tentativi.lastOrNull;
    // schermi bassi (iPhone SE) o testo grande: orbe e tasti più bassi, così la frase di Surrexi si vede senza scorrere
    final basso = MediaQuery.sizeOf(context).height < 760;
    return Scaffold(
        body: Cosmo(
            scena: 'atlante',
            lettura: true,
            child: SafeArea(
                child: Column(children: [
              ListTile(
                  title: Text(widget.titolo, style: serif(21)),
                  trailing: TextButton(
                      onPressed: widget.esci, child: Text(tr('Salta')))),
              Expanded(
                  child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                    Center(
                        child: OrbAffinita(
                            percentuale: t?.percentuale ?? 0,
                            parola: t?.parola,
                            dimensione: basso ? 76 : 100)),
                    Pannello(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(
                              tr('Indizio {indizio} di {indizi}', {'indizio': indizio + 1, 'indizi': widget.enigma.indizi.length}),
                              style: const TextStyle(color: kOroChiaro)),
                          Text(widget.enigma.indizi[indizio],
                              style:
                                  const TextStyle(color: kTesto, fontSize: 17)),
                          if (!fine)
                            TextButton(
                                onPressed: () => setState(() {
                                      if (indizio + 1 <
                                          widget.enigma.indizi.length) {
                                        indizio++;
                                      } else {
                                        svelata = true;
                                      }
                                    }),
                                child: Text(
                                    indizio + 1 < widget.enigma.indizi.length
                                        ? tr('Altro indizio')
                                        : tr('Svela la risposta'))),
                        ])),
                    const SizedBox(height: 8),
                    Row(children: [
                      Image.asset(kImgPersonaggio('aehtra', 'base'),
                          width: 52, height: 52),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(
                              fine
                                  ? tr('La parola è «{parola}».', {'parola': widget.enigma.parola})
                                  : t == null
                                      ? tr('Sono Surrexi. Leggi l’indizio e prova la prima parola che ti viene in mente.')
                                      : tr('«{parola}» ha {percentuale} di affinità. Una percentuale più alta ti porta più vicino alla soluzione.', {'parola': t.parola, 'percentuale': formattaPct(t.percentuale)}),
                              style: const TextStyle(color: kTesto)))
                    ]),
                  ])),
              if (fine)
                Padding(
                    padding: const EdgeInsets.all(14),
                    child: widget.azioni(context))
              else
                Padding(
                    padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
                    child: Column(children: [
                      if (avviso.isNotEmpty)
                        Text(avviso, style: const TextStyle(color: kOroChiaro)),
                      Semantics(
                          liveRegion: true,
                          child: Text(
                              parola.isEmpty ? tr('Scrivi una parola…') : parola,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: serif(20))),
                      Tastiera(
                          altezzaTasto: basso ? 34 : null,
                          onLettera: (l) => setState(() {
                                if (parola.length < 48) parola += l;
                              }),
                          onCancella: () => setState(() {
                                if (parola.isNotEmpty)
                                  parola =
                                      parola.substring(0, parola.length - 1);
                              }),
                          onInvio: invia),
                    ])),
            ]))));
  }
}
