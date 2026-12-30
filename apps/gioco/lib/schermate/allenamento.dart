import 'dart:async' show unawaited;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../widget/scena_musica.dart';
import '../widget/stato_vuoto.dart';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/regia_surrexi.dart';
import '../widget/ritratto_vivo.dart';
import '../servizi/effetti.dart';
import '../tema.dart';
import '../widget/orbi.dart';
import '../widget/costellazione_tentativi.dart';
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
  final a = Partita.rispostaConSegni(e, t) ?? sasd.valuta(e, t);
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
  final Widget? celebrazione;

  /// Primi 3 minuti (13/12/2026): la prima partita del nuovo giocatore è guidata. Si parte dagli
  /// indizi più chiari, Mira aiuta da sola dopo qualche tentativo (un indizio in più, poi le
  /// lettere) e spiega in una riga cosa sta succedendo. Regole dal pannello admin:
  /// `primi.indiziFacili` (2: quanti indizi, dai più chiari; 0 = tutti), `primi.aiutoDopo`
  /// (3 tentativi; 0 = niente aiuto automatico), `primi.consigli` (true: frasi brevi di Mira).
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
      this.celebrazione,
      this.guidata = false,
      this.onFine});
  @override
  State<Allenamento> createState() => _AllenamentoState();
}

class _AllenamentoState extends State<Allenamento> with ScenaMusica<Allenamento> {
  @override
  String get scenaMusica => 'solo';

  late final partita = Partita(widget.enigma, widget.gioco.sasd);
  String parola = '', avviso = '';
  late int indizio = primoIndizio;
  bool svelata = false;

  @override
  void initState() {
    super.initState();
    Effetti.preparaTasti();
    if (kIsWeb) unawaited(widget.gioco.preparaLegamiDalServer(widget.enigma));
  }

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
  final _regia = RegiaSurrexi();
  String? _consiglio;
  int _battuta = 1;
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
    if (!automatico) Effetti.suono(widget.guidata ? 'surrexi' : 'indizio');
    aiuti++;
    _battuta++;
    _consiglio = null;
    tentativiDaAiuto = 0;
    messaggioAiuto = !automatico
        ? (!widget.guidata ? null : lettere > 0
            ? tr('Guarda come inizia la parola. Ti viene in mente qualcosa?')
            : tr('Metti insieme gli indizi. A cosa ti fanno pensare?'))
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

  bool _cerca = false;
  Future<void> invia() async {
    if (_finita || _cerca || parola.trim().isEmpty) return;
    final g = widget.gioco;
    final tentativo = parola.trim();
    if (kIsWeb || g.sasd.daCercare(tentativo, widget.enigma)) {
      _cerca = true;
      try {
        await Future.wait([
          if (kIsWeb) g.preparaLegamiDalServer(widget.enigma, attesa: const Duration(milliseconds: 1500)),
          if (g.sasd.daCercare(tentativo, widget.enigma)) g.cercaParola(tentativo, widget.enigma),
        ]);
      } finally {
        _cerca = false;
      }
      if (parola.trim() != tentativo) return;
      if (!mounted || _finita || parola.trim().isEmpty) return;
    }
    final esito = partita.prova(parola.trim(), valutazione: valutaAllenamento(widget.gioco.sasd, widget.enigma, parola.trim()));
    if (esito.tipo == TipoEsito.risolto) {
      Effetti.vibraSoluzione();
      Effetti.suono('trovata');
      widget.risolta?.call(widget.enigma, partita.tentativi.last.parola);
      _concludi('vinta');
    } else if (esito.tipo == TipoEsito.valido && esito.tentativo != null) {
      Effetti.tentativo(esito.tentativo!.percentuale);
    }
    setState(() {
      avviso = switch (esito.tipo) {
        TipoEsito.ripetuto => tr('Hai già provato questa parola.'),
        TipoEsito.sconosciuta =>
          tr('Questa parola manca dal dizionario. Provane un’altra.'),
        _ => '',
      };
      parola = '';
      if (esito.tipo == TipoEsito.ripetuto || esito.tipo == TipoEsito.sconosciuta) return;
      messaggioAiuto = null;
      _consiglio = null;
      _battuta++;
      // aiuto gentile: dopo qualche tentativo valido senza trovarla, Mira dà da sola un aiuto
      if (aiutoDopo > 0 && !partita.risolta && esito.tipo != TipoEsito.ripetuto && esito.tipo != TipoEsito.sconosciuta) {
        tentativiDaAiuto++;
        if (tentativiDaAiuto >= aiutoDopo) aiuta(automatico: true);
      }
      if (consigli && !partita.risolta && messaggioAiuto == null && partita.tentativi.length > 1) {
        final ultimo = partita.tentativi.last;
        _consiglio = _regia.consiglio(partita, ultimo, fraseSurrexi(ultimo));
      }
    });
  }

  /// Le lettere già date, con i trattini per quelle mancanti: «S P _ _ _ _ _ _».
  String get traccia {
    final r = widget.enigma.parola.toUpperCase().runes.toList();
    return [for (var i = 0; i < r.length; i++) i < lettere ? String.fromCharCode(r[i]) : '_'].join(' ');
  }

  /// La frase di Mira sotto l'indizio.
  String fraseSurrexi(Tentativo? t) {
    if (partita.risolta && widget.guidata) {
      if (partita.tentativi.length == 1) {
        return tr('«{parola}» al primo colpo! Domani ti aspetta una nuova parola.', {'parola': widget.enigma.parola});
      }
      return tr('Bravissimo! «{parola}» trovata in {n} tentativi. Ogni giorno c’è una parola nuova da scoprire.', {'parola': widget.enigma.parola, 'n': partita.tentativi.length});
    }
    if (partita.risolta || svelata) return tr('La parola è «{parola}».', {'parola': widget.enigma.parola});
    if (messaggioAiuto != null) return messaggioAiuto!;
    if (t == null) return tr('Sono Mira. Leggi l’indizio e prova la prima parola che ti viene in mente.');
    if (_consiglio != null) return _consiglio!;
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
        StatoVuoto(arte: 'atlante', frase: tr("Enigma non disponibile su questo telefono: aggiorna l'app."),
          azione: tr('Salta'), onTap: widget.esci),
      ])));
    }
    final fine = partita.risolta || svelata;
    final t = partita.tentativi.lastOrNull;
    final frase = fraseSurrexi(t);
    final incoraggia = partita.risolta || (t != null && t.percentuale >= 60 && t == partita.classifica.first);
    final umore = partita.risolta ? StatoVivo.felice
        : svelata ? StatoVivo.riposo
        : messaggioAiuto != null ? StatoVivo.pensa
        : incoraggia ? StatoVivo.felice
        : t != null ? StatoVivo.pensa : StatoVivo.parla;
    // schermi bassi (iPhone SE) o testo grande: orbe e tasti più bassi, così la frase di Mira si vede senza scorrere
    final basso = MediaQuery.sizeOf(context).height < 760 || MediaQuery.textScalerOf(context).scale(16) > 20;
    final vittoria = partita.risolta && widget.celebrazione != null;
    // Lascia spazio alle parole sui due lati dell'orbe anche a partita finita.
    final compatto = !fine && MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).vertical < 650;
    // Prima del primo tentativo i lati dell'orbe sono ancora liberi.
    // Sui telefoni bassi ospitano titolo e uscita, lasciando leggibile la guida.
    final aperturaBreve = compatto && t == null;
    final massimo = vittoria ? (basso ? 130.0 : 174.0) : (compatto ? 72.0 : basso ? 84.0 : 126.0);
    final diametro = ((MediaQuery.sizeOf(context).width - 32 - 2 * 72) / 1.5)
        .clamp(72.0, massimo).toDouble();
    final salta = Tooltip(
      message: "${tr('Salta')} · ${widget.titolo}",
      child: TextButton(onPressed: widget.esci, child: Text(tr('Salta'))),
    );
    final quadro = RiquadroAffinita(
        diametro: diametro,
        tentativi: partita.tentativi,
        risolta: partita.risolta,
        impulso: t?.ordine,
        orbe: OrbAffinita(
          percentuale: t?.percentuale ?? 0,
          ultimoTentativo: t?.ordine,
          parola: t?.parola,
          dimensione: diametro,
        ),
      );
    return Scaffold(
        body: Cosmo(
            scena: 'atlante',
            lettura: true,
            child: SafeArea(
                child: Column(children: [
              Expanded(
                  child: LayoutBuilder(builder: (context, box) => SingleChildScrollView(
                    key: ValueKey(vittoria),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: Column(
                        mainAxisAlignment: vittoria ? MainAxisAlignment.spaceEvenly : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                    if (vittoria)
                      Padding(
                        padding: const EdgeInsets.only(top: 16, bottom: 8),
                        child: Semantics(header: true, child: Text(
                          tr('Hai trovato la parola'),
                          textAlign: TextAlign.center,
                          style: serif(24, color: kOroChiaro),
                        )),
                      )
                    else if (aperturaBreve)
                      Row(children: [
                        Expanded(child: Semantics(header: true, child: Text(widget.titolo, style: serif(18)))),
                        SizedBox(width: diametro * 1.5, child: quadro),
                        Expanded(child: Align(alignment: Alignment.centerRight, child: salta)),
                      ])
                    else
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(widget.titolo, style: serif(21)),
                        trailing: fine ? null : salta),
                    if (!aperturaBreve) quadro,
                    if (vittoria) widget.celebrazione!,
                    Pannello(
                        padding: compatto ? const EdgeInsets.fromLTRB(12, 8, 12, 0) : EdgeInsets.fromLTRB(16, 13, 16, fine ? 16 : 4),
                        margin: EdgeInsets.only(top: compatto ? 4 : 8),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Wrap(spacing: 12, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                            Text(
                                tr('Indizio {indizio} di {indizi}', {'indizio': indizio - primoIndizio + 1, 'indizi': widget.enigma.indizi.length - primoIndizio}),
                                style: const TextStyle(color: kOroChiaro, letterSpacing: .6, fontSize: 13, fontWeight: FontWeight.w700)),
                            ExcludeSemantics(child: Wrap(spacing: 4, children: [
                              for (int i = primoIndizio; i < widget.enigma.indizi.length; i++)
                                Icon(i <= indizio ? Icons.auto_awesome : Icons.circle_outlined,
                                  size: 12, color: i <= indizio ? kOroChiaro : kSmorto),
                            ])),
                          ]),
                          const SizedBox(height: 5),
                          Semantics(liveRegion: true, child: Text(widget.enigma.indizi[indizio],
                              style: TextStyle(color: kTesto, fontSize: basso ? 17 : 19, fontWeight: FontWeight.w600, height: 1.32))),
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
                    Container(
                      margin: EdgeInsets.only(top: compatto ? 6 : 10, bottom: 6),
                      padding: compatto ? const EdgeInsets.all(6) : const EdgeInsets.fromLTRB(6, 8, 12, 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          incoraggia ? const Color(0xFF382A35) : const Color(0xFF162944),
                          const Color(0xF5101028),
                        ]),
                        border: Border.all(color: (incoraggia ? kOro : kCiano).withValues(alpha: .36)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(children: [
                        if (MediaQuery.accessibleNavigationOf(context))
                          Image.asset(kImgPersonaggio('aehtra', 'base'), width: 52, height: 52, excludeFromSemantics: true)
                        else
                          ExcludeSemantics(child: RitrattoVivo(id: 'aehtra', cerchio: 52, stato: umore,
                            battuta: _battuta, parlaPer: RegiaSurrexi.letturaMs(frase) / 1000)),
                        const SizedBox(width: 8),
                        Expanded(child: Semantics(
                          liveRegion: true,
                          child: Text(frase, style: const TextStyle(color: kTesto, fontSize: 14.5, height: 1.36)),
                        )),
                      ]),
                    ),
                  ]))))),
              if (fine)
                Padding(
                    padding: const EdgeInsets.all(14),
                    child: widget.azioni(context))
              else
                Padding(
                    padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
                    child: Column(children: [
                      if (avviso.isNotEmpty)
                        Semantics(liveRegion: true, child: Text(avviso, textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro))),
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 5),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xE909091A),
                          border: Border.all(color: parola.isEmpty ? kBordoOro : kOro),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Semantics(liveRegion: true, child: Text(
                          parola.isEmpty ? tr('Scrivi una parola…') : parola,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: parola.isEmpty ? kSmorto : kOroChiaro,
                            fontWeight: FontWeight.w600, fontSize: basso ? 16 : 18,
                          ),
                        )),
                      ),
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
