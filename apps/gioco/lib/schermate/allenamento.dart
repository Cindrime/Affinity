import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/orbi.dart';
import '../widget/tastiera.dart';
import '../servizi/lingua.dart';
import '../servizi/aspetto_remoto.dart';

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

/// La prima parola «spiaggia» non è nel catalogo: in italiano l'archivio delle percentuali non ha la sua
/// riga e ogni tentativo usciva «manca dal dizionario» (trovato 15/12/2026 con la prova da PC). Senza riga
/// la percentuale si calcola dai vettori, come nelle altre lingue.
Affinita valutaAllenamento(Sasd sasd, Enigma e, String t) {
  final a = sasd.valuta(e, t);
  if (!a.datiMancanti) return a;
  final pr = sasd.percentualeDaVettori(e.parola, a.parola);
  return pr == null ? a : Affinita(pr, a.parola, correttaDa: a.correttaDa);
}

/// Una partita di prova usa la valutazione reale, senza accreditare premi per i replay.
class Allenamento extends StatefulWidget {
  final Gioco gioco;
  final Enigma enigma;
  final String titolo;
  final Future<void> Function(Enigma, String)? risolta;
  final VoidCallback esci;
  final Widget Function(BuildContext) azioni;

  /// Primi 3 minuti (13/12/2026): la prima partita del nuovo giocatore è guidata. Si parte dagli
  /// indizi più chiari, Surrexi aiuta da sola dopo qualche tentativo (un indizio in più, poi le
  /// lettere) e spiega in una riga cosa sta succedendo. Regole dal pannello admin:
  /// `primi.indiziFacili` (2: quanti indizi, dai più chiari; 0 = tutti), `primi.aiutoDopo`
  /// (3 tentativi; 0 = niente aiuto automatico), `primi.consigli` (true: frasi brevi di Surrexi).
  final bool guidata;

  /// Fine della partita (una volta sola): «vinta» o «svelata», tentativi validi, aiuti dati.
  final void Function(String esito, int tentativi, int aiuti)? onFine;
  const Allenamento(
      {super.key,
      required this.gioco,
      required this.enigma,
      required this.titolo,
      required this.esci, this.risolta,
      required this.azioni,
      this.guidata = false,
      this.onFine});
  @override
  State<Allenamento> createState() => _AllenamentoState();
}

class _AllenamentoState extends State<Allenamento> {
  late final partita = Partita(widget.enigma, widget.gioco.sasd);
  String parola = '', avviso = '';
  late int indizio = primoIndizio;
  bool svelata = false;

  // ---- prima partita guidata
  /// Il primo indizio mostrato: nella partita guidata si parte dai più chiari (gli ultimi).
  late final int primoIndizio = widget.guidata
      ? (widget.enigma.indizi.length - AspettoRemoto.regola<int>('primi.indiziFacili', 2)).clamp(0, widget.enigma.indizi.length - 1)
      : 0;
  late final int aiutoDopo = widget.guidata ? AspettoRemoto.regola<int>('primi.aiutoDopo', 3) : 0;
  late final bool consigli = widget.guidata && AspettoRemoto.regola<bool>('primi.consigli', true);
  /// Lettere della soluzione già mostrate (al massimo metà parola).
  int lettere = 0, tentativiDaAiuto = 0, aiuti = 0;
  String? messaggioAiuto;
  bool _finita = false;
  int get maxLettere => (widget.enigma.parola.runes.length / 2).ceil();
  bool get altriIndizi => indizio + 1 < widget.enigma.indizi.length;

  /// Un aiuto in più: prima gli indizi, poi le lettere. Falso se non c'è più niente da dare.
  bool aiuta({required bool automatico}) {
    if (altriIndizi) {
      indizio++;
    } else if (widget.guidata && lettere < maxLettere) {
      lettere++;
    } else {
      return false;
    }
    aiuti++;
    tentativiDaAiuto = 0;
    messaggioAiuto = !automatico
        ? null
        : lettere > 0
            ? tr('Ti do una mano: guarda le lettere qui sopra.')
            : tr('Ti do una mano: ecco un altro indizio.');
    return true;
  }

  void _concludi(String esito) {
    if (_finita) return;
    _finita = true;
    widget.onFine?.call(esito, partita.tentativi.length, aiuti);
  }

  void invia() {
    if (parola.trim().isEmpty) return;
    final esito = partita.prova(parola.trim(), valutazione: valutaAllenamento(widget.gioco.sasd, widget.enigma, parola.trim()));
    if (esito.tipo == TipoEsito.risolto) {
      widget.risolta?.call(widget.enigma, partita.tentativi.last.parola);
      _concludi('vinta');
    }
    setState(() {
      avviso = switch (esito.tipo) {
        TipoEsito.ripetuto => tr('Hai già provato questa parola.'),
        TipoEsito.sconosciuta =>
          tr('Questa parola manca dal dizionario. Provane un’altra.'),
        _ => '',
      };
      parola = '';
      messaggioAiuto = null;
      // aiuto gentile: dopo qualche tentativo valido senza trovarla, Surrexi dà da sola un aiuto
      if (aiutoDopo > 0 && !partita.risolta && esito.tipo != TipoEsito.ripetuto && esito.tipo != TipoEsito.sconosciuta) {
        tentativiDaAiuto++;
        if (tentativiDaAiuto >= aiutoDopo) aiuta(automatico: true);
      }
    });
  }

  /// Le lettere già date, con i trattini per quelle mancanti: «S P _ _ _ _ _ _».
  String get traccia {
    final r = widget.enigma.parola.toUpperCase().runes.toList();
    return [for (var i = 0; i < r.length; i++) i < lettere ? String.fromCharCode(r[i]) : '_'].join(' ');
  }

  /// La frase di Surrexi sotto l'indizio.
  String fraseSurrexi(Tentativo? t) {
    if (partita.risolta && widget.guidata) {
      return tr('Bravissimo! «{parola}» trovata in {n} tentativi. Ogni giorno c’è una parola nuova da scoprire.', {'parola': widget.enigma.parola, 'n': partita.tentativi.length});
    }
    if (partita.risolta || svelata) return tr('La parola è «{parola}».', {'parola': widget.enigma.parola});
    if (t == null) return tr('Sono Surrexi. Leggi l’indizio e prova la prima parola che ti viene in mente.');
    if (messaggioAiuto != null) return messaggioAiuto!;
    if (consigli && partita.tentativi.length > 1) {
      final migliore = partita.classifica.first;
      if (migliore.percentuale >= 60) {
        return tr('Fuochino! «{parola}» è molto vicina ({percentuale}): cerca una parola simile.', {'parola': migliore.parola, 'percentuale': formattaPct(migliore.percentuale)});
      }
      return tr('La più vicina finora è «{parola}» ({percentuale}). Parti da lì e rileggi l’indizio.', {'parola': migliore.parola, 'percentuale': formattaPct(migliore.percentuale)});
    }
    return tr('«{parola}» ha {percentuale} di affinità. Una percentuale più alta ti porta più vicino alla soluzione.', {'parola': t.parola, 'percentuale': formattaPct(t.percentuale)});
  }

  @override
  Widget build(BuildContext context) {
    if (widget.enigma.indizi.isEmpty) {
      return Scaffold(body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(tr("Enigma non disponibile su questo telefono: aggiorna l'app.")),
        TextButton(onPressed: widget.esci, child: Text(tr('Salta'))),
      ])));
    }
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
              Expanded(
                  child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(widget.titolo, style: serif(21)),
                        // a parola trovata (o svelata) «Salta» non ha più senso: resta solo «Continua» in basso
                        trailing: fine ? null : Tooltip(
                            message: "${tr('Salta')} · ${widget.titolo}",
                            child: TextButton(
                            onPressed: widget.esci, child: Text(tr('Salta'))))),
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
                              tr('Indizio {indizio} di {indizi}', {'indizio': indizio - primoIndizio + 1, 'indizi': widget.enigma.indizi.length - primoIndizio}),
                              style: const TextStyle(color: kOroChiaro)),
                          Text(widget.enigma.indizi[indizio],
                              style:
                                  const TextStyle(color: kTesto, fontSize: 17)),
                          // partita guidata: le lettere della soluzione date come aiuto
                          if (lettere > 0 && !fine)
                            Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Semantics(
                                    label: tr('Inizia con «{inizio}» e ha {n} lettere', {'inizio': String.fromCharCodes(widget.enigma.parola.runes.take(lettere)).toUpperCase(), 'n': widget.enigma.parola.runes.length}),
                                    child: ExcludeSemantics(child: Text(traccia, style: serif(20, color: kOroChiaro, spacing: .12))))),
                          if (!fine)
                            TextButton(
                                onPressed: () => setState(() {
                                      if (!aiuta(automatico: false)) {
                                        svelata = true;
                                        _concludi('svelata');
                                      }
                                    }),
                                child: Text(
                                    altriIndizi
                                        ? tr('Altro indizio')
                                        : widget.guidata && lettere < maxLettere
                                            ? tr('Dammi una lettera')
                                            : tr('Svela la risposta'))),
                        ])),
                    const SizedBox(height: 8),
                    Row(children: [
                      Image.asset(kImgPersonaggio('aehtra', 'base'),
                          width: 52, height: 52),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Semantics(
                              liveRegion: true,
                              child: Text(fraseSurrexi(t),
                              style: const TextStyle(color: kTesto))))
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
                                      String.fromCharCodes(parola.runes.take(parola.runes.length - 1));
                              }),
                          onInvio: invia),
                    ])),
            ]))));
  }
}
