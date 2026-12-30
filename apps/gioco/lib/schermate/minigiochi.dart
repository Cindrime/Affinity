import '../widget/scrigno_premio_3d.dart';
import '../widget/icona_ricompensa.dart';
import '../widget/modalita/campo_parola.dart';
import '../widget/modalita/fregi_mini.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/listino.dart';
import '../servizi/rotazione_mini.dart';
import '../servizi/effetti.dart';
import '../tema.dart';
import '../widget/tastiera.dart';
import '../widget/stato_vuoto.dart';
import 'partita.dart';
import 'avventura.dart' show SchermataSvela, temaDelCatalogo;
import 'filo.dart';
import 'bivio.dart';
import '../servizi/modi.dart';
import '../servizi/catena_giorno.dart';
import '../servizi/aspetto_remoto.dart';
import 'negozio.dart' show Intestazione;
import '../servizi/lingua.dart';
import '../servizi/categorie_nomi.dart';
import '../servizi/grafica_nuova.dart';

/// Parole del catalogo adatte ai minigiochi (una sola parola, conosciuta dal SASD), con il loro tema.
List<(String, String)> _parole(Gioco g) => [
      for (final e in g.catalogo.liberi)
        if (!g.catalogoFermi.contains(e.id) && !e.parola.contains(' ') &&
            (g.sasd.percentuali?.contiene(e.parola) ?? g.sasd.conosce(e.parola)))
          (e.parola, temaDelCatalogo(g, e) ?? 'Varie'),
    ];

RotazioneMini _rotazione(Gioco g) =>
    RotazioneMini.di(g, g.account.codice, Lingua.codice.value);

/// Somiglianza 0..100 come la vede il giocatore (stessa scala delle percentuali del gioco).
double _sim(Gioco g, String a, String b) => g.sasd.valuta(g.perParola(a), b).percentuale ?? 0;

/// Legame tra due parole qualsiasi, nei due versi: «limone» e «giallo» sono legate qualunque venga prima.
/// L'archivio italiano ha solo le soluzioni degli enigmi ed è severo (limone-giallo 1,8%), perché lì si cerca
/// una parola precisa. Qui basta un legame, quindi vale anche la vicinanza nei vettori, come già nelle altre lingue.
double? legameLibero(Gioco g, String a, String b) {
  final s = g.sasd;
  final valori = [
    s.valuta(g.perParola(a), b).percentuale, s.valuta(g.perParola(b), a).percentuale,
    s.percentualeDaVettori(a, b), s.percentualeDaVettori(b, a),
  ].whereType<double>();
  return valori.isEmpty ? null : valori.reduce(math.max);
}

String _pct(double p) => formattaPct(p);

/// Salva il record anche quando il premio è nullo o il server ha già
/// applicato il tetto. Il punteggio non dipende dal numero di monete.
Future<bool> salvaRecordMini(Progressi p, String gioco, int punti) async =>
    (await _salvaMini(p, gioco, punti, saldoServer: false)).record;

typedef EsitoMini = ({bool record, PremioModo premio, bool doppio});

Future<EsitoMini> concludiMini(Gioco g, String gioco, int punti) =>
    _salvaMini(g.progressi, gioco, punti,
        saldoServer: g.account.registrato && g.account.economiaAttiva);

Future<EsitoMini> _salvaMini(Progressi p, String gioco, int punti, {required bool saldoServer}) async {
  final nuovo = punti > (p.recordMini[gioco] ?? 0);
  if (nuovo) p.recordMini[gioco] = punti;
  final previsto = moneteMinigioco(gioco, punti);
  final doppio = MinigiocoDelGiorno.e(gioco);
  final monete = await p.riscuotiPremio('minigioco', previsto, saldoServer: saldoServer);
  return (record: nuovo, premio: PremioModo(previsto, monete), doppio: doppio);
}

/// Monete di una partita a un minigioco: un decimo dei punti (al massimo 60), doppie se è il minigioco del giorno.
int moneteMinigioco(String gioco, int punti) =>
    Listino.premio('minigioco', math.min(60, punti ~/ 10) * MinigiocoDelGiorno.moltiplicatore(gioco));

Widget _catalogoVuoto(Gioco gioco, String titolo, String arte) => Scaffold(
  body: Cosmo(scena: 'lanterne', child: SafeArea(child: ListView(children: [
    Intestazione(gioco: gioco, titolo: titolo),
    StatoVuoto.informativo(arte: arte, frase: tr('Catalogo non disponibile.')),
  ]))),
);

/// Protegge solo le zone di lettura, lasciando visibile la scena di gioco.
class _PianoMini extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const _PianoMini({required this.child, this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10)});

  @override
  Widget build(BuildContext context) {
    final contrasto = MediaQuery.highContrastOf(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: contrasto ? kOroChiaro : const Color(0x707D82B0)),
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: contrasto
              ? const [Color(0xFF101126), Color(0xFF101126)]
              : const [Color(0xF01E1B3D), Color(0xE00B1028)],
        ),
      ),
      child: child,
    );
  }
}

class _ObiettivoMini extends StatelessWidget {
  final Widget stato;
  final String istruzioni;
  final Widget? parole;
  const _ObiettivoMini({required this.stato, required this.istruzioni, this.parole});

  @override
  Widget build(BuildContext context) => _PianoMini(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      DefaultTextStyle.merge(
        textAlign: TextAlign.center,
        style: const TextStyle(color: kOroChiaro, fontSize: 14, fontWeight: FontWeight.w700),
        child: stato,
      ),
      if (parole != null) ...[const SizedBox(height: 6), parole!],
      const SizedBox(height: 5),
      Text(istruzioni, textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 14, height: 1.32)),
    ]),
  );
}

class _Fine extends StatelessWidget {
  final String titolo, testo;
  final int punti;
  final EsitoMini esito;
  bool get record => esito.record;
  final VoidCallback onAncora;
  final String gioco;
  const _Fine({required this.gioco, required this.titolo, required this.testo, required this.punti, required this.esito, required this.onAncora});
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: RiquadroIllustrato(cielo: 110,
            arte: GraficaNuova.c(kImgArte('carta_$gioco')) ? 'carta_$gioco' : 'lanterne',
            child: Padding(padding: const EdgeInsets.all(14),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (record) ...[
                const IconaAffinity(Icons.emoji_events_rounded, lato: 46),
                const SizedBox(height: 10),
              ],
              Semantics(header: true, child: Text(titolo, textAlign: TextAlign.center, style: serif(23))),
              const SizedBox(height: 8),
              Text(trN(punti, '{n} punto', '{n} punti'), textAlign: TextAlign.center, style: serif(28, color: kOro)),
              if (record) Text(tr('Nuovo record!'), textAlign: TextAlign.center, style: TextStyle(color: kCiano, fontWeight: FontWeight.w800)),
              Text(esito.premio.testo(suffisso: esito.doppio ? tr(' · ×2 minigioco del giorno') : ''), textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
              const SizedBox(height: 10),
              Text(testo, textAlign: TextAlign.center, style: const TextStyle(color: kTesto, height: 1.4)),
              const SizedBox(height: 16),
              PulsanteOro(tr('Ancora'), onTap: onAncora),
              TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Basta così'), style: TextStyle(color: kSmorto))),
            ])),
          ),
        ),
      );
}

// Quando la tastiera di gioco lascia posto al risultato, il tasto Invio
// continua a funzionare anche da PC. Tenerlo premuto non salta la manche.
class _AvantiMini extends StatelessWidget {
  final bool ultima;
  final VoidCallback onTap;
  const _AvantiMini({required this.ultima, required this.onTap});

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    onKeyEvent: (_, evento) {
      if (evento.logicalKey != LogicalKeyboardKey.enter &&
          evento.logicalKey != LogicalKeyboardKey.numpadEnter) return KeyEventResult.ignored;
      if (evento is KeyDownEvent) onTap();
      return KeyEventResult.handled;
    },
    child: PulsanteOro(ultima ? tr('Risultati') : tr('Avanti'), onTap: onTap),
  );
}

class _Scrivi extends StatefulWidget {
  final String suggerimento;
  final void Function(String) onInvio;
  const _Scrivi({required this.suggerimento, required this.onInvio});
  @override
  State<_Scrivi> createState() => _ScriviState();
}

class _ScriviState extends State<_Scrivi> {
  String _t = '';
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        CampoParola(parola: _t, invito: widget.suggerimento),
        const SizedBox(height: 8),
        Tastiera(
          onLettera: (l) => setState(() {
            if (_t.length < 40) _t += l;
          }),
          onCancella: () => setState(() {
            if (_t.isNotEmpty) _t = _t.substring(0, _t.length - 1);
          }),
          onInvio: () {
            final w = _t.trim();
            if (w.isEmpty) return;
            setState(() => _t = '');
            widget.onInvio(w);
          },
        ),
      ]);
}

// ================================================================ idea 21: Catena

/// Catena: 60 secondi per costruire la catena più lunga; ogni parola deve essere vicina almeno al 25% alla precedente
/// (era 35%: con il motore del gioco quasi nessuna parola ci arrivava, QA 7/12), nei due versi: vedi [legameLibero].
class SchermataCatena extends StatefulWidget {
  final Gioco gioco;
  const SchermataCatena({super.key, required this.gioco});
  @override
  State<SchermataCatena> createState() => _SchermataCatenaState();
}

class _SchermataCatenaState extends State<SchermataCatena> {
  static const _soglia = 25.0, _secondi = 60;
  final _rnd = math.Random();
  late List<(String, double)> _catena;
  int _resta = _secondi, _punti = 0;
  Timer? _t;
  String? _msg;
  (String, double)? _respinta;
  bool _fine = false;
  late EsitoMini _esito;

  bool _disponibile = true;
  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _nuova();
  }

  CatenaGiorno? _sfida;
  bool get _delGiorno => _sfida != null;

  /// Almeno 3 parole del gioco legate oltre la soglia: la catena ha davvero dove andare.
  bool _buonaPartenza(List<(String, String)> p, String w) => p.where((x) => x.$1 != w && _sim(g, w, x.$1) >= _soglia).take(3).length == 3;

  void _nuova({bool giornaliera = true}) {
    _valutando = false;
    final sfida = giornaliera ? CatenaGiorno.inizio(DateTime.now()) : null;
    var prima = sfida?.parola(g.catalogo, g.sasd);
    _sfida = prima != null ? sfida : null;
    if (prima == null) {
      final p = _parole(g);
      if (p.isEmpty) {
        _disponibile = false;
        return;
      }
      final libere = _rotazione(g).ordine(SerieMini.catena, p.map((x) => x.$1), _rnd);
      prima = libere.firstWhere((w) => _buonaPartenza(p, w), orElse: () => libere.first);
      _rotazione(g).mostra(SerieMini.catena, prima);
    }
    _catena = [(prima, 100)];
    _resta = _secondi;
    _punti = 0;
    _fine = false;
    _msg = null;
    _respinta = null;
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted) return;
      setState(() => _resta--);
      if (_resta <= 0) {
        t.cancel();
        // Il giocatore può uscire mentre si salva il record.
        final gioco = g, partita = _sfida;
        final sessione = (gioco.account.token, gioco.account.codice);
        final r = await concludiMini(gioco, 'catena', _punti);
        if (partita != null && sessione == (gioco.account.token, gioco.account.codice)) {
          await Modi(gioco.progressi).salvaCatena(partita, _punti);
        }
        if (mounted) setState(() {
          _fine = true;
          _esito = r;
        });
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  bool _valutando = false;
  Future<void> _invia(String w) async {
    if (_fine || _valutando || _resta <= 0) return;
    _respinta = null;
    if (g.sasd.daCercare(w)) {
      _valutando = true;
      final partita = _catena;
      await g.cercaParola(w);
      if (!identical(_catena, partita)) return;
      _valutando = false;
      if (!mounted || _fine || _resta <= 0) return;
    }
    final p = g.sasd.forma(w) ?? normalizza(w);
    if (!g.sasd.conosce(p)) return setState(() => _msg = tr('Non conosco «{p}»', {'p': p}));
    if (_catena.any((x) => x.$1 == p)) return setState(() => _msg = tr('«{p}» è già nella catena', {'p': p}));
    final ultima = _catena.last.$1;
    // Il plurale o un'altra forma della stessa parola non è un anello nuovo.
    if (g.sasd.valuta(g.perParola(ultima), p).esatta || g.sasd.valuta(g.perParola(p), ultima).esatta) {
      return setState(() => _msg = tr('«{p}» è già nella catena', {'p': p}));
    }
    // Catena conserva la regola del massimo nei due versi, vettori compresi.
    var s = legameLibero(g, ultima, p);
    if (g.r9Disponibile || s == null) {
      _valutando = true;
      final partita = _catena;
      final voti = await Future.wait([
        g.valutaEnigma(g.perParola(ultima), p),
        if (g.r9Disponibile) g.valutaEnigma(g.perParola(p), ultima),
      ]);
      for (final voto in voti) {
        final v = voto.percentuale;
        if (v != null && (s == null || v > s)) s = v;
      }
      if (!identical(_catena, partita)) return;
      _valutando = false;
      if (!mounted || _fine || _resta <= 0) return;
      if (s == null) return setState(() => _msg = tr('Percentuale non disponibile. Riprova.'));
    }
    final legame = s;
    if (legame < _soglia) {
      Effetti.vibra(1);
      return setState(() => _respinta = (p, legame));
    }
    Effetti.suono('vicino');
    setState(() {
      _catena.add((p, legame));
      _punti += 10 + (legame ~/ 10) + _catena.length;
      _resta = math.min(_secondi, _resta + 3);
      _msg = tr('+{catena} · +3 secondi', {'catena': 10 + (legame ~/ 10) + _catena.length});
    });
  }

  // La tessera valida resta l'ancora della catena. Il tentativo che manca
  // la soglia è separato dagli anelli conquistati, anche per VoiceOver.
  Widget _legameRespinto(String parola, double valore) {
    final descrizione = tr('«{p}» è al {s} da «{last}»: serve almeno {soglia}', {
      'p': parola, 's': _pct(valore), 'last': _catena.last.$1, 'soglia': _pct(_soglia),
    });
    const colore = Color(0xFFFFB9AA);
    return Semantics(
      liveRegion: true, label: descrizione, excludeSemantics: true,
      child: _PianoMini(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(children: [
          const Icon(Icons.link_off_rounded, color: colore, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Wrap(
            alignment: WrapAlignment.spaceBetween, spacing: 8, runSpacing: 3,
            children: [
              Text(parola, style: const TextStyle(color: colore, fontWeight: FontWeight.w700)),
              Text('${_pct(valore)} < ${_pct(_soglia)}',
                  style: const TextStyle(color: kTesto, fontSize: 13)),
            ],
          )),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compatto = MediaQuery.sizeOf(context).height < 650 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;
    final regola = tr("Scrivi una parola legata all'ultima (almeno 25%). Ogni anello dà +3 secondi.");
    final titolo = _delGiorno ? tr('Catena del giorno') : tr('Catena');
    final stato = SizedBox(width: double.infinity, child: Wrap(
                          alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8,
                          children: [
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.timer_outlined, color: kOroChiaro, size: 20),
                              const SizedBox(width: 5),
                              Text('$_resta s', style: TextStyle(
                                color: _resta <= 10 ? const Color(0xFFFF9999) : kOroChiaro,
                                fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()], fontSize: 18)),
                            ]),
                            Text(trN(_punti, '{n} punto', '{n} punti'), style: const TextStyle(fontSize: 17, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
                          ],
                        ));
    return !_disponibile
      ? _catalogoVuoto(g, tr('Catena'), 'carta_catena')
      : Scaffold(
        body: Cosmo(scena: 'lanterne', 
          child: SafeArea(
            child: _fine
                ? ListView(children: [
                    _Fine(
                      gioco: 'catena',
                      titolo: tr('Catena di {catena}', {'catena': _catena.length - 1}),
                      testo: _catena.map((x) => x.$1).join(' → '),
                      punti: _punti,
                      esito: _esito,
                      onAncora: () => setState(() => _nuova(giornaliera: false))),
                    if (_delGiorno)
                      Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                        child: _PianoMini(padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(children: [
                            TextButton(onPressed: () => setState(_nuova),
                              child: Text(tr('Riprova la catena del giorno'), textAlign: TextAlign.center,
                                  style: const TextStyle(color: kOroChiaro))),
                            if (g.account.registrato) _AmiciCatena(gioco: g, sfida: _sfida!),
                          ]),
                        ),
                      ),
                  ])
                : Column(children: [
                    if (compatto)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: _PianoMini(
                          padding: const EdgeInsets.fromLTRB(0, 0, 12, 4),
                          child: Row(children: [
                            BackButton(color: kOroChiaro),
                            Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Semantics(header: true, child: Text(titolo, style: serif(17),
                                  textAlign: TextAlign.center)),
                              DefaultTextStyle.merge(style: const TextStyle(
                                color: kOroChiaro, fontWeight: FontWeight.w700), child: stato),
                            ])),
                          ]),
                        ),
                      )
                    else ...[
                      Intestazione(gioco: g, titolo: titolo),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: _ObiettivoMini(stato: stato, istruzioni: regola),
                      ),
                    ],
                    Expanded(
                      child: ListView(reverse: true, padding: EdgeInsets.symmetric(horizontal: 12, vertical: compatto ? 3 : 8), children: [
                        for (final (i, x) in _catena.indexed.toList().reversed) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: const Color(0xEF11152D), borderRadius: BorderRadius.circular(12),
                              border: i == _catena.length - 1 ? Border.all(color: kBordoOro) : null,
                            ),
                            child: Row(children: [
                              const CustomPaint(size: Size.square(19), painter: IncisioneMini(FregioMini.anelli)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FittedBox(
                                  alignment: AlignmentDirectional.centerStart,
                                  fit: BoxFit.scaleDown,
                                  child: Text(x.$1, maxLines: 1, style: TextStyle(
                                    color: i == _catena.length - 1 ? kOroTitolo : kTesto,
                                    fontWeight: i == _catena.length - 1 ? FontWeight.w700 : FontWeight.w500,
                                    fontSize: i == _catena.length - 1 ? 22 : 16)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (i > 0) Text(_pct(x.$2), style: TextStyle(color: i == _catena.length - 1 ? kCiano : kSmorto)),
                            ]),
                          ),
                          if (i == _catena.length - 1 && _respinta != null)
                            _legameRespinto(_respinta!.$1, _respinta!.$2)
                          else if (i == _catena.length - 1 && _msg != null)
                            _PianoMini(child: TestoAnnunciato(_msg!,
                              style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700))),
                        ],
                        if (compatto) Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(regola, textAlign: TextAlign.center,
                            style: const TextStyle(color: kTesto, fontSize: 14, height: 1.32)),
                        ),
                      ]),
                    ),
                    Padding(padding: const EdgeInsets.fromLTRB(10, 0, 10, 8), child: _Scrivi(suggerimento: tr('Parola legata…'), onInvio: _invia)),
                  ]),
          ),
        ),
      );
  }
}

// ================================================================ idea 22: Intruso

/// Intruso: 5 parole, 4 dello stesso tema e una no. 10 manche, più sei veloce più punti.
class SchermataIntruso extends StatefulWidget {
  final Gioco gioco;
  const SchermataIntruso({super.key, required this.gioco});
  @override
  State<SchermataIntruso> createState() => _SchermataIntrusoState();
}

class _SchermataIntrusoState extends State<SchermataIntruso> {
  final _rnd = math.Random();
  late Map<String, List<String>> _perTema;
  int _manche = 0, _punti = 0, _giuste = 0;
  late List<String> _scelte;
  late String _intruso, _tema;
  DateTime _inizio = DateTime.now();
  String? _scelta;
  bool _fine = false;
  late EsitoMini _esito;

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _perTema = {};
    final viste = <String>{};
    for (final (p, t) in _parole(g)) {
      if (t != 'Varie' && viste.add(p)) _perTema.putIfAbsent(t, () => []).add(p);
    }
    _perTema.removeWhere((k, v) => v.length < 4 || k == 'Varie');
    // servono almeno due temi con 4 parole note al motore della lingua: altrimenti niente partita
    // (prima: errore e schermata rossa se il motore della lingua non conosceva ancora le parole)
    if (_pronto) _prossima();
  }

  bool get _pronto => _perTema.length >= 2;

  void _prossima() {
    final temi = _perTema.keys.toList();
    // il tema giusto e l'intruso: si sceglie l'intruso più lontano dal gruppo tra alcuni candidati
    _tema = _rotazione(g).ordine(SerieMini.intruso, temi, _rnd).first;
    _rotazione(g).mostra(SerieMini.intruso, _tema);
    // il gruppo: tra 6 parole del tema le 4 più legate tra loro, così nessuna sembra a sua volta l'intrusa
    // (giro da giocatore nuovo 18/12/2026: «stazione» con camion, tram, autobus e l'intrusa «zebra»)
    final pescate = ([..._perTema[_tema]!]..shuffle(_rnd)).take(6).toList();
    double legame(String x, List<String> con) =>
        con.where((y) => y != x).map((y) => _sim(g, x, y)).fold(0.0, (a, b) => a + b) / (con.length - 1);
    while (pescate.length > 4) {
      pescate.sort((a, b) => legame(a, pescate).compareTo(legame(b, pescate)));
      pescate.removeAt(0);
    }
    final gruppo = pescate..shuffle(_rnd);
    // un intruso non deve essere più vicino al gruppo di quanto lo sia la parola del gruppo meno legata
    final sogliaGruppo = gruppo.map((x) => legame(x, gruppo)).reduce(math.min);
    // difficoltà crescente (dicembre 2026): all'inizio l'intruso più lontano dal gruppo,
    // poi via via uno più vicino, fino a quasi confondersi con gli altri nelle ultime manche
    final candidati = <(String, double)>[];
    // 16 tentativi (erano 8): alcuni candidati ora si scartano perché troppo vicini al gruppo
    for (var k = 0; k < 16; k++) {
      final altro = temi[_rnd.nextInt(temi.length)];
      if (altro == _tema) continue;
      final c = _perTema[altro]![_rnd.nextInt(_perTema[altro]!.length)];
      if (gruppo.contains(c) || candidati.any((x) => x.$1 == c)) continue;
      final vicinanza = gruppo.map((x) => _sim(g, x, c)).reduce((a, b) => a + b) / 4;
      if (vicinanza >= sogliaGruppo) continue;
      candidati.add((c, vicinanza));
    }
    candidati.sort((a, b) => a.$2.compareTo(b.$2));
    final livello = candidati.isEmpty ? 0 : ((candidati.length - 1) * _manche / 9).round().clamp(0, candidati.length - 1);
    _intruso = candidati.isEmpty ? _perTema[temi.firstWhere((t) => t != _tema)]!.first : candidati[livello].$1;
    _scelte = [...gruppo, _intruso]..shuffle(_rnd);
    _scelta = null;
    _inizio = DateTime.now();
  }

  bool _finalizzando = false;
  Future<EsitoMini>? _premio;
  void _scegli(String w) {
    if (_scelta != null) return;
    final giusto = w == _intruso;
    final sec = DateTime.now().difference(_inizio).inMilliseconds / 1000;
    setState(() {
      _scelta = w;
      if (giusto) {
        _giuste++;
        _punti += 20 + math.max(0, (30 - sec * 3).round()).toInt() + 2 * _manche; // le ultime manche, più difficili, valgono di più
      }
    });
    Effetti.suono(giusto ? 'trovata' : 'freddo');
    annuncia(context, '${giusto ? tr('Giusto! «{p}» era l\'intruso.', {'p': _intruso}) : tr('No: l\'intruso era «{p}».', {'p': _intruso})} '
        '${tr('Le altre erano di «{tema}»', {'tema': nomeCategoria(_tema)})}');
    // Si accredita all'ultima risposta anche se si esce leggendo il risultato.
    if (_manche == 9) _premio = concludiMini(g, 'intruso', _punti);
  }

  Future<void> _avanti() async {
    if (_scelta == null || _finalizzando || _fine) return;
    if (_manche == 9) {
      _finalizzando = true;
      final r = await _premio!;
      if (mounted) setState(() {
        _fine = true;
        _finalizzando = false;
        _esito = r;
      });
      return;
    }
    setState(() {
      _manche++;
      _prossima();
    });
  }

  @override
  Widget build(BuildContext context) => !_pronto
      ? Scaffold(body: Cosmo(scena: 'lanterne', child: SafeArea(child: Column(children: [
          Intestazione(gioco: g, titolo: tr('Intruso')),
          Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
            StatoVuoto.informativo(arte: 'carta_intruso',
              frase: tr('Intruso non è ancora pronto in questa lingua. Riprova tra poco.')),
          ])),
        ]))))
      : Scaffold(
        body: Cosmo(scena: 'lanterne', 
          child: SafeArea(
            child: _fine
                ? _Fine(
                    gioco: 'intruso',
                    titolo: tr('Intruso'),
                    testo: _giuste == 1 ? tr('Un intruso scovato su 10.') : tr('{giuste} intrusi scovati su 10.', {'giuste': _giuste}),
                    punti: _punti,
                    esito: _esito,
                    onAncora: () => setState(() {
                          _manche = _punti = _giuste = 0;
                          _fine = false;
                          _prossima();
                        }))
                : Column(children: [
                    Intestazione(gioco: g, titolo: tr('Intruso')),
                    Expanded(child: ListView(key: ValueKey(_manche), padding: const EdgeInsets.fromLTRB(18, 8, 18, 16), children: [
                    _ObiettivoMini(
                      stato: Text(tr('Manche {manche} di 10 · {punti} punti', {'manche': _manche + 1, 'punti': _punti})),
                      istruzioni: tr('Quale parola non c\'entra con le altre?'),
                    ),
                    const SizedBox(height: 12),
                    for (final w in _scelte)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: _scelta == null
                              ? const Color(0xFF141832)
                              : w == _intruso
                                  ? const Color(0xFF1F5A3A)
                                  : w == _scelta
                                      ? const Color(0xFF5A1F2A)
                                      : const Color(0xFF141832),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kBordoOro)),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: _scelta == null ? () => _scegli(w) : null,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 58),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Row(children: [
                                const CustomPaint(size: Size.square(24), painter: IncisioneMini(FregioMini.cristallo)),
                                Expanded(child: Text(w, textAlign: TextAlign.center, style: serif(21, color: kOroTitolo))),
                                SizedBox(width: 24, child: _scelta == null ? null
                                    : w == _intruso ? const Icon(Icons.check_circle_rounded, color: Color(0xFFA8FFCA))
                                    : w == _scelta ? const Icon(Icons.cancel_rounded, color: Color(0xFFFFB9AA)) : null),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ])),
                    if (_scelta != null) Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .22),
                          child: SingleChildScrollView(child: _PianoMini(child: Column(children: [
                            Text(_scelta == _intruso
                                ? tr("Giusto! «{p}» era l'intruso.", {'p': _intruso})
                                : tr("No: l'intruso era «{p}».", {'p': _intruso}),
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
                            Text(tr('Le altre erano di «{tema}»', {'tema': nomeCategoria(_tema)}),
                              textAlign: TextAlign.center, style: const TextStyle(color: kTesto)),
                          ]))),
                        ),
                        const SizedBox(height: 8),
                        _AvantiMini(ultima: _manche == 9, onTap: _avanti),
                      ]),
                    ),
                  ]),
          ),
        ),
      );
}

// ================================================================ idea 23: Ponte

/// Ponte: due parole lontane; trova una parola vicina a tutte e due. 5 manche.
class SchermataPonte extends StatefulWidget {
  final Gioco gioco;
  const SchermataPonte({super.key, required this.gioco});
  @override
  State<SchermataPonte> createState() => _SchermataPonteState();
}

class _SchermataPonteState extends State<SchermataPonte> {
  final _rnd = math.Random();
  int _manche = 0, _punti = 0, _tentativi = 0;
  late String _a, _b;
  String? _msg, _aehtra;
  (String, double, double)? _mio, _mira;
  Future<EsitoMini>? _premio;
  bool _finalizzando = false;
  double _migliore = 0;
  bool _fine = false, _chiusa = false;
  late EsitoMini _esito;
  bool _disponibile = true;
  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _prossima();
  }

  final _usate = <String>{};
  final _ponti = MemoriaPonte();

  void _prossima() {
    final p = _parole(g);
    if (p.length < 2) {
      _disponibile = false;
      return;
    }
    final ordine = _rotazione(g).ordine(SerieMini.ponte, p.map((x) => x.$1), _rnd);
    _ponti.prepara(ordine, g.sasd);
    double valore(String a, String b) => _sim(g, a, b);
    final c = coppiaConPonte(ordine, _usate, (a, b) => _ponti.collegati(a, b, valore));
    if (c != null) {
      _a = c.$1;
      _b = c.$2;
    } else {
      // Una lingua con poche parole può non offrire alcuna coppia valida.
      // Evita di cercarla all'infinito senza modificare la soglia del gioco.
      _disponibile = false;
      for (final a in ordine) {
        final b = ordine.where((w) => w != a && _sim(g, a, w) <= 40).firstOrNull;
        if (b == null) continue;
        _a = a;
        _b = b;
        _disponibile = true;
        break;
      }
      if (!_disponibile) return;
    }
    _usate..add(_a)..add(_b);
    _rotazione(g)..mostra(SerieMini.ponte, _a)..mostra(SerieMini.ponte, _b);
    _tentativi = 0;
    _migliore = 0;
    _msg = _aehtra = null;
    _mio = _mira = null;
    _chiusa = false;
  }

  bool _cerca = false;
  Future<void> _invia(String w) async {
    if (_chiusa || _cerca) return;
    if (g.sasd.daCercare(w)) {
      final coppia = (_a, _b);
      _cerca = true;
      await g.cercaParola(w);
      _cerca = false;
      if (!mounted || _chiusa || coppia != (_a, _b)) return;
    }
    final p = g.sasd.forma(w) ?? normalizza(w);
    if (!g.sasd.conosce(p)) return setState(() => _msg = tr('Non conosco «{p}»', {'p': p}));
    if (p == _a || p == _b) return setState(() => _msg = tr('Non vale usare le due parole!'));
    final coppia = (_a, _b);
    _cerca = true;
    final (sa, sb) = await _votiPonte(p);
    _cerca = false;
    if (!mounted || _chiusa || coppia != (_a, _b)) return;
    final v = math.min(sa, sb);
    _tentativi++;
    if (_mio == null || v > _migliore) {
      _mio = (p, sa, sb);
      _migliore = v;
    }
    setState(() => _msg = tr('«{p}»: {sa} con {a}, {sb} con {b} → ponte {v}', {'p': p, 'sa': _pct(sa), 'a': _a, 'sb': _pct(sb), 'b': _b, 'v': _pct(v)}));
    if (_tentativi >= 3) _chiudi();
  }

  /// Il ponte di Mira e quanto vale: se lo raggiungi o lo superi, +10 punti.
  Future<(double,double)> _votiPonte(String p) async {
    if (!g.r9Disponibile) return (_sim(g, _a, p), _sim(g, _b, p));
    final voti = await Future.wait([for (final w in [_a, _b]) g.valutaEnigma(g.perParola(w), p)]);
    return (voti.first.percentuale ?? 0.0, voti.last.percentuale ?? 0.0);
  }

  double _ponteAehtra = 0;
  double _valorePonte(String x) => math.min(_sim(g, _a, x), _sim(g, _b, x));

  /// Il ponte più alto tra quello dei vettori e le parole del gioco: la coppia è scelta proprio perché
  /// tra queste ce n'è uno vero (22/12/2026: fiume/nave mostrava «sotterraneo» al 2%, con «canoa» al 26%).
  String? _ponteDiSurrexi() {
    var migliore = g.sasd.ponte(_a, _b);
    var valore = migliore == null ? 0.0 : _valorePonte(migliore);
    for (final (w, _) in _parole(g)) {
      if (w == _a || w == _b) continue;
      final v = _valorePonte(w);
      if (v > valore) (migliore, valore) = (w, v);
    }
    return migliore;
  }

  bool get _bonusPonte => _aehtra != null && _migliore > 0 && _migliore >= _ponteAehtra;

  String get _messaggioPonte {
    if (_migliore == _ponteAehtra) {
      return _bonusPonte ? "${tr('In parità')} · +${tr('{n} punti', {'n': 10})}" : tr('In parità');
    }
    if (_bonusPonte) return tr('Hai fatto meglio di Mira: +10 punti!');
    return tr('Ti mancava {migliore} per arrivarci.', {'migliore': _pct(_ponteAehtra - _migliore)});
  }

  Future<void> _chiudi() async {
    if (_chiusa || _cerca || _tentativi == 0) return;
    _cerca = true;
    final x = _ponteDiSurrexi();
    final valori = x == null ? null : await _votiPonte(x);
    _cerca = false;
    if (!mounted || _chiusa) return;
    setState(() {
      _chiusa = true;
      _punti += (_migliore * 1.5).round();
      _aehtra = x;
      _mira = x == null || valori == null ? null : (x, valori.$1, valori.$2);
      _ponteAehtra = _mira == null ? 0 : math.min(_mira!.$2, _mira!.$3);
      if (_bonusPonte) _punti += 10;
    });
    if (_mira != null) annuncia(context, _messaggioPonte);
    if (_manche == 4) _premio = concludiMini(g, 'ponte', _punti);
  }

  Future<void> _avanti() async {
    if (!_chiusa || _finalizzando || _fine) return;
    if (_manche == 4) {
      _finalizzando = true;
      final r = await _premio!;
      if (mounted) setState(() {
        _fine = true;
        _finalizzando = false;
        _esito = r;
      });
      return;
    }
    setState(() {
      _manche++;
      _prossima();
    });
  }

  // Lato più debole evidenziato in entrambi i ponti. Solo punteggi già
  // calcolati, nessuna nuova ricerca durante i ridisegni.
  Widget _ponte(String chi, (String, double, double) ponte) {
    final (parola, a, b) = ponte;
    final valore = math.min(a, b);
    Widget lato(String nome, double percentuale) => Column(children: [
      Text(nome, textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 14)),
      Text(_pct(percentuale), textAlign: TextAlign.center, style: TextStyle(
        color: percentuale == valore ? kOroChiaro : kSmorto,
        fontWeight: percentuale == valore ? FontWeight.w800 : FontWeight.normal,
      )),
    ]);
    return Semantics(
      excludeSemantics: true,
      label: '$chi. ${tr('«{p}»: {sa} con {a}, {sb} con {b} → ponte {v}', {
        'p': parola, 'sa': _pct(a), 'a': _a, 'sb': _pct(b), 'b': _b, 'v': _pct(valore),
      })}',
      child: _PianoMini(child: Column(children: [
        Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
          Text(chi, style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700)),
          Text(parola, style: serif(20, color: kOroTitolo), textAlign: TextAlign.center),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: lato(_a, a)),
          const CustomPaint(size: Size.square(22), painter: IncisioneMini(FregioMini.ponte)),
          Expanded(child: lato(_b, b)),
        ]),
      ])),
    );
  }

  @override
  Widget build(BuildContext context) => !_disponibile
      ? _catalogoVuoto(g, tr('Ponte'), 'carta_ponte')
      : Scaffold(
        body: Cosmo(scena: 'lanterne', 
          child: SafeArea(
            child: _fine
                ? _Fine(
                    gioco: 'ponte',
                    titolo: tr('Ponte'),
                    testo: tr('Cinque ponti costruiti.'),
                    punti: _punti,
                    esito: _esito,
                    onAncora: () => setState(() {
                          _usate.clear();
                          _manche = _punti = 0;
                          _fine = false;
                          _prossima();
                        }))
                : Column(children: [
                    Intestazione(gioco: g, titolo: tr('Ponte')),
                    Expanded(child: SingleChildScrollView(key: ValueKey((_manche, _chiusa)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Column(children: [
                    _ObiettivoMini(
                      stato: Text(tr('Ponte {manche} di 5 · {punti} punti · tentativo {tentativi}/3',
                        {'manche': _manche + 1, 'punti': _punti, 'tentativi': _chiusa ? _tentativi : math.min(3, _tentativi + 1)})),
                      parole: _chiusa ? null : LayoutBuilder(builder: (context, limiti) {
                        final stile = serif(24, color: kOroTitolo);
                        final scala = MediaQuery.textScalerOf(context);
                        final misura = TextPainter(
                          text: TextSpan(text: _a + _b, style: DefaultTextStyle.of(context).style.merge(stile)),
                          textDirection: Directionality.of(context), textScaler: scala,
                        )..layout();
                        final verticale = misura.width + 46 > limiti.maxWidth;
                        misura.dispose();
                        if (verticale) {
                          return Column(mainAxisSize: MainAxisSize.min, children: [
                            ParoleIntere(_a, stile: stile),
                            const RotatedBox(quarterTurns: 1, child: CustomPaint(size: Size.square(20), painter: IncisioneMini(FregioMini.ponte))),
                            ParoleIntere(_b, stile: stile),
                          ]);
                        }
                        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Flexible(child: ParoleIntere(_a, stile: stile)),
                          const Padding(padding: EdgeInsets.symmetric(horizontal: 8),
                            child: CustomPaint(size: Size.square(26), painter: IncisioneMini(FregioMini.ponte))),
                          Flexible(child: ParoleIntere(_b, stile: stile)),
                        ]);
                      }),
                      istruzioni: _chiusa && _mira != null
                          ? _messaggioPonte
                          : tr('Trova una parola vicina a tutte e due: vale la più bassa delle due percentuali.'),
                    ),
                    if (_chiusa) ...[
                      const SizedBox(height: 8),
                      _ponte(tr('Tu'), _mio!),
                      if (_mira case final mira?) ...[
                        const SizedBox(height: 8),
                        _ponte(tr('Mira'), mira),
                      ],
                    ] else if (_msg != null) ...[
                      const SizedBox(height: 12),
                      _PianoMini(child: Column(children: [
                        TestoAnnunciato(_msg!, textAlign: TextAlign.center, style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700)),
                        if (_mio case final mio?) ...[
                          const SizedBox(height: 8),
                          Text(tr('Il tuo ponte migliore: {migliore}', {'migliore': '${mio.$1} · ${_pct(_migliore)}'}),
                              textAlign: TextAlign.center, style: const TextStyle(color: kOro)),
                        ],
                      ])),
                    ],
                    ]))),
                    if (_chiusa)
                      Padding(padding: const EdgeInsets.all(12),
                        child: _AvantiMini(ultima: _manche == 4, onTap: _avanti)),
                    if (!_chiusa && _tentativi > 0)
                      TextButton(style: TextButton.styleFrom(backgroundColor: const Color(0xEE13132D)), onPressed: _chiudi, child: Text(tr('Mi basta questo ponte'), style: TextStyle(color: kOroChiaro))),
                    if (!_chiusa)
                      Padding(padding: const EdgeInsets.fromLTRB(10, 0, 10, 8), child: _Scrivi(suggerimento: tr('La parola ponte…'), onInvio: _invia)),
                  ]),
          ),
        ),
      );
}

// ================================================================ idea 24: Ordina

/// Ordina: metti 5 parole in ordine di vicinanza alla parola segreta (che si vede).
class SchermataOrdina extends StatefulWidget {
  final Gioco gioco;
  const SchermataOrdina({super.key, required this.gioco});
  @override
  State<SchermataOrdina> createState() => _SchermataOrdinaState();
}

class _SchermataOrdinaState extends State<SchermataOrdina> {
  final _rnd = math.Random();
  int _manche = 0, _punti = 0;
  late String _centro;
  late List<String> _parole5, _giusto;
  late Map<String, double> _vic;
  bool _controllato = false, _fine = false;
  late EsitoMini _esito;
  bool _disponibile = true;
  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _prossima();
  }

  /// Distanza minima tra le percentuali delle 5 parole: larga all'inizio, stretta alla fine
  /// (dicembre 2026: difficoltà crescente, 14 → 4 punti di percentuale).
  double get _distanza => (14 - 2.5 * _manche).clamp(4, 14).toDouble();

  void _prossima() {
    final p = _parole(g);
    if (p.map((x) => x.$1).toSet().length < 6) {
      _disponibile = false;
      return;
    }
    final centri = _rotazione(g).ordine(SerieMini.ordina, p.map((x) => x.$1), _rnd);
    final limite = math.min(30, centri.length);
    for (var tent = 0; tent < limite; tent++) {
      _centro = centri[tent];
      // 5 parole a distanze ben diverse: una vicina, alcune medie, una lontana
      final candidati = centri.where((w) => w != _centro).toList()..shuffle(_rnd);
      _vic = {for (final w in candidati) w: _sim(g, _centro, w)};
      candidati.sort((a, b) => _vic[b]!.compareTo(_vic[a]!));
      final scelte = <String>[];
      for (final w in candidati) {
        if (scelte.every((x) => (_vic[x]! - _vic[w]!).abs() >= _distanza)) scelte.add(w);
        if (scelte.length == 5) break;
      }
      if (tent == limite - 1 && scelte.length < 5) {
        for (final w in candidati) {
          if (!scelte.any((x) => _vic[x] == _vic[w])) scelte.add(w);
          if (scelte.length == 5) break;
        }
        for (final w in candidati) {
          if (scelte.length >= 5) break;
          if (!scelte.contains(w)) scelte.add(w);
        }
        scelte.sort((a,b) => _vic[b]!.compareTo(_vic[a]!));
      }
      if (scelte.length == 5 || tent == limite - 1) {
        _giusto = scelte;
        _parole5 = [...scelte]..shuffle(_rnd);
        // Evita una manche già risolta, anche con la tolleranza del controllo.
        if (List.generate(5, _corretta).every((ok) => ok)) {
          _parole5 = _parole5.reversed.toList();
        }
        _rotazione(g).mostra(SerieMini.ordina, _centro);
        break;
      }
    }
    _controllato = false;
  }

  // Stessa tolleranza per punti, colori, icone e annuncio accessibile.
  bool _corretta(int i) => (_vic[_parole5[i]]! - _vic[_giusto[i]]!).abs() < 2;

  Future<EsitoMini>? _premio;
  Future<void> _controlla() async {
    if (_controllato || _fine) return;
    final giusti = List.generate(5, _corretta).where((ok) => ok).length;
    setState(() {
      _controllato = true;
      _punti += giusti * (20 + 2 * _manche) + (giusti == 5 ? 50 : 0);
    });
    if (_manche == 4) _premio = concludiMini(g, 'ordina', _punti);
    Effetti.suono(giusti >= 4 ? 'trovata' : giusti >= 2 ? 'vicino' : 'freddo');
    annuncia(context, '${trN(giusti, '{n} posizione giusta su 5.', '{n} posizioni giuste su 5.')} ${tr('Ordine giusto: {giusto}', {'giusto': _giusto.join(', ')})}');
  }

  Future<void> _avanti() async {
    if (!_controllato || _fine || _manche >= 5) return;
    if (++_manche >= 5) {
      final r = await _premio!;
      if (mounted) setState(() {
          _fine = true;
          _esito = r;
        });
      return;
    }
    setState(_prossima);
  }

  Widget _posizione(int da, int a) => Semantics(
    label: tr('Dalla posizione {da} alla {a}', {'da': da + 1, 'a': a + 1}),
    excludeSemantics: true,
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(a < da ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: 17, color: const Color(0xFFFFBDBD)),
      Text('${a + 1}', style: const TextStyle(color: Color(0xFFFFBDBD), fontWeight: FontWeight.w800)),
    ]),
  );

  @override
  Widget build(BuildContext context) => !_disponibile
      ? _catalogoVuoto(g, tr('Ordina'), 'carta_ordina')
      : Scaffold(
        body: Cosmo(scena: 'lanterne', 
          child: SafeArea(
            child: _fine
                ? _Fine(
                    gioco: 'ordina',
                    titolo: tr('Ordina'),
                    testo: tr('Cinque manche completate.'),
                    punti: _punti,
                    esito: _esito,
                    onAncora: () => setState(() {
                          _manche = _punti = 0;
                          _fine = false;
                          _prossima();
                        }))
                : Column(children: [
                    Intestazione(gioco: g, titolo: tr('Ordina')),
                    Expanded(
                      child: ReorderableListView(
                        key: ValueKey(_manche),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        header: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ObiettivoMini(
                            stato: Text(tr('Manche {manche} di 5 · {punti} punti', {'manche': _manche + 1, 'punti': _punti})),
                            parole: Semantics(header: true, child: Text(_centro.toUpperCase(),
                              textAlign: TextAlign.center, style: serif(28))),
                            istruzioni: _controllato
                                ? trN(List.generate(5, _corretta).where((ok) => ok).length,
                                    '{n} posizione giusta su 5.', '{n} posizioni giuste su 5.')
                                : MediaQuery.accessibleNavigationOf(context)
                                ? tr('Con VoiceOver: scorri su o giù su una parola per spostarla. Dalla più vicina (in alto) alla più lontana.')
                                : tr('Trascina: dalla più vicina (in alto) alla più lontana.'),
                          ),
                        ),
                        buildDefaultDragHandles: !_controllato,
                        onReorder: (a, b) => setState(() {
                          if (_controllato) return;
                          if (b > a) b--;
                          _parole5.insert(b, _parole5.removeAt(a));
                        }),
                        children: [
                          for (final (i, w) in _parole5.indexed)
                            Padding(
                              key: ValueKey(w),
                              padding: const EdgeInsets.only(bottom: 8),
                              child: CustomPaint(
                                foregroundPainter: const IncisioneMini(FregioMini.pergamena),
                                child: Container(
                              constraints: const BoxConstraints(minHeight: 56),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: !_controllato
                                    ? const Color(0xFF141832)
                                    : _corretta(i)
                                        ? const Color(0xFF1F5A3A)
                                        : const Color(0xFF5A1F2A),
                                border: Border.all(color: kBordoOro),
                              ),
                              child: Row(children: [
                                Text('${i + 1}.', style: const TextStyle(color: kOro, fontWeight: FontWeight.w800)),
                                const SizedBox(width: 10),
                                Expanded(child: Text(w, style: const TextStyle(color: kTesto, fontSize: 18))),
                                if (_controllato) ...[
                                  const SizedBox(width: 6),
                                  Text(_pct(_vic[w]!), style: const TextStyle(color: kOroChiaro)),
                                  const SizedBox(width: 4),
                                  if (_corretta(i))
                                    const Icon(Icons.check_rounded, size: 18, color: Color(0xFF8EE6B0))
                                  else
                                    _posizione(i, _giusto.indexOf(w)),
                                ],
                                if (!_controllato) const Icon(Icons.drag_handle, color: kSmorto),
                              ]),
                            ))),
                        ],
                      ),
                    ),
                    if (_controllato) Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .22),
                        child: SingleChildScrollView(child: _PianoMini(child:
                          Text(tr('Ordine giusto: {giusto}', {'giusto': _giusto.join(' › ')}),
                            textAlign: TextAlign.center, style: const TextStyle(color: kCiano)))))),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: PulsanteOro(_controllato ? tr('Avanti') : tr('Controlla'), onTap: _controllato ? _avanti : _controlla),
                    ),
                  ]),
          ),
        ),
      );
}

// ================================================================ idea 31: forziere del giorno

/// Il forziere del giorno: si apre dopo la prima vittoria della giornata.
Future<void> apriForziere(BuildContext context, Gioco g) async {
  final p = g.progressi, oggi = Progressi.giorno(DateTime.now());
  if (p.forziereGiorno == oggi) return;
  final sessione = (g.account.token, g.account.codice);
  final rnd = math.Random();
  final premi = <(String, void Function())>[
    (tr('40 monete'), () => p.monete += 40),
    (tr('80 monete'), () => p.monete += 80),
    (tr('2 gettoni'), () => p.gettoni += 2),
    (tr('1 scudo'), () => p.scudi += 1),
    (tr('150 monete'), () => p.monete += 150),
  ];
  final pesi = [40, 25, 18, 12, 5];
  var k = 0;
  if (g.account.economiaAttiva && g.account.registrato) {
    // economia sul server: il premio lo estrae il server, una volta al giorno
    final (j, errore) = await g.account.acc('forziere-apri');
    if (p.forziereGiorno == oggi) return;
    final stessoProfilo = sessione == (g.account.token, g.account.codice);
    if (j == null) {
      // Anche una sessione appena scaduta deve spiegare l'errore.
      if ((stessoProfilo || !g.account.registrato) && context.mounted && ModalRoute.isCurrentOf(context) != false) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
            content: Text(errore ?? tr('Il forziere non si apre adesso: riprova tra poco.')), backgroundColor: const Color(0xFF141832)));
      }
      return;
    }
    if (!stessoProfilo) return;
    k = (j['indice'] as num? ?? 0).toInt().clamp(0, premi.length - 1);
    p.gettoni += (j['gettoni'] as num? ?? 0).toInt();
    p.scudi = (p.scudi + (j['scudi'] as num? ?? 0).toInt()).clamp(0, Progressi.maxScudi);
    g.account.applicaSaldo(j['saldo']);
  } else {
    var r = rnd.nextInt(100);
    while (r >= pesi[k]) {
      r -= pesi[k];
      k++;
    }
    premi[k].$2();
  }
  p.forziereGiorno = oggi;
  await p.salva();
  if (!context.mounted || ModalRoute.of(context)?.isCurrent == false ||
      sessione != (g.account.token, g.account.codice)) return;
  Effetti.suono('moneta');
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: const Color(0xFF141832),
      scrollable: true,
      title: Text(tr('Forziere del giorno'), textAlign: TextAlign.center, style: serif(22)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        ScrignoPremio3D(premio: switch (k) {
          2 => Bottino.gettone,
          3 => Bottino.scudo,
          _ => Bottino.moneta,
        }),
        const SizedBox(height: 6),
        Text(premi[k].$1, style: serif(26, color: kOro)),
        const SizedBox(height: 4),
        Text(tr('Torna domani: il forziere si riapre con la prima vittoria.'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto)),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Grazie!'), style: TextStyle(color: kOroChiaro)))],
    ),
  );
}

// ================================================================ idea 17: l'enigma personale del giorno

/// Ogni giorno un enigma scelto per te (sul tuo livello e sul tema dove vai peggio): +40 monete se lo risolvi.
Future<void> giocaPersonale(BuildContext context, Gioco g) async {
  final p = g.progressi, oggi = Progressi.giorno(DateTime.now());
  final parti = (p.personale ?? '').split('|');
  Enigma? e;
  if (parti.length >= 2 && parti[0] == oggi) e = g.catalogo.liberi.where((x) => x.id == parti[1]).firstOrNull;
  if (parti.length == 3 && parti[0] == oggi && parti[2] == 'fatto') {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('L\'enigma di oggi è già risolto: domani ne arriva un altro.'))));
    return;
  }
  if (e == null) {
    e = g.enigmaPerTe(rnd: math.Random(oggi.hashCode ^ g.account.codice.hashCode), tema: g.temaDebole);
    p.personale = '$oggi|${e.id}';
    await p.salva();
  }
  if (!context.mounted) return;
  await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => SchermataPartita(unoSolo: true, 
      gioco: g,
      enigma: e!,
      modo: Modo.classic,
      titolo: tr('IL TUO ENIGMA DI OGGI'),
      onFine: (x) {
        if (!x.risolta) return;
        p.personale = '$oggi|${e!.id}|fatto';
        p.guadagna('enigma-personale', 40);
      },
    ),
  ));
}

// ================================================================ menu dei minigiochi

class SchermataMinigiochi extends StatelessWidget {
  final Gioco gioco;
  const SchermataMinigiochi({super.key, required this.gioco});

  // Catalogo, accesso rapido e pagina devono seguire lo stesso manifesto.
  static List<String> get disponibili => AspettoRemoto.ordina('minigiochi', {
    for (final id in MinigiocoDelGiorno.giochi)
      if (AspettoRemoto.funzione(id)) id: id,
  });

  static String get riepilogo {
    final nomi = MinigiocoDelGiorno.nomi;
    final oggi = MinigiocoDelGiorno.oggi;
    return [
      for (final id in disponibili)
        id == oggi ? tr('{nome} (oggi monete ×2)', {'nome': nomi[id]!}) : nomi[id]!,
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final r = gioco.progressi.recordMini;
    Widget voce(String id) {
      final titolo = MinigiocoDelGiorno.nomi[id]!;
      final (testo, pagina) = switch (id) {
        'filo' => (tr('Scopri il tema nascosto di cinque parole.'), SchermataFilo(gioco: gioco)),
        'catena' => (tr('Lega le parole in 60 secondi.'), SchermataCatena(gioco: gioco)),
        'intruso' => (tr('Smaschera la parola fuori posto.'), SchermataIntruso(gioco: gioco)),
        'ponte' => (tr('Una parola vicina a due parole lontane.'), SchermataPonte(gioco: gioco)),
        'ordina' => (tr('Metti le parole in ordine di vicinanza.'), SchermataOrdina(gioco: gioco)),
        'svela' => (tr('Un\'immagine da scoprire tessera dopo tessera.'), SchermataSvela(gioco: gioco)),
        _ => throw StateError(id),
      };
      final oggi = MinigiocoDelGiorno.e(id);
      return TesseraCeleste(
        arte: kImgArte('carta_$id'),
        titolo: titolo, altezza: oggi ? 122 : 132,
        testo: '${oggi ? '${tr('OGGI ×2')} · ' : ''}$testo${(r[id] ?? 0) > 0 ? '\n${tr('Record personale: {punti}', {'punti': r[id]!})}' : ''}',
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => pagina));
          if (context.mounted) (context as Element).markNeedsBuild();
        },
      );
    }
    final oggi = disponibili.where(MinigiocoDelGiorno.e).toList();
    final altri = [for (final id in disponibili) if (!MinigiocoDelGiorno.e(id)) id];
    return Scaffold(
      body: Cosmo(scena: 'lanterne', 
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: gioco, titolo: tr('Minigiochi')),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 20), children: [
                if (oggi.isNotEmpty) ...[
                  SoprattitoloCeleste(tr('Minigioco del giorno')),
                  const SizedBox(height: 9),
                  for (final id in oggi) voce(id),
                  const SizedBox(height: 16),
                  SoprattitoloCeleste(tr('Il laboratorio')),
                  const SizedBox(height: 9),
                ],
                for (var i = 0; i < altri.length; i += 2)
                  Padding(padding: const EdgeInsets.only(bottom: 11), child: CoppiaCeleste(children: [
                    voce(altri[i]), if (i + 1 < altri.length) voce(altri[i + 1]),
                  ])),
                if (AspettoRemoto.funzione('bivio')) InvitoBivio(gioco: gioco),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// I punti degli amici nella Catena del giorno (stessa parola di partenza per tutti).
class _AmiciCatena extends StatefulWidget {
  final Gioco gioco;
  final CatenaGiorno sfida;
  const _AmiciCatena({required this.gioco, required this.sfida});

  @override
  State<_AmiciCatena> createState() => _AmiciCatenaState();
}

class _AmiciCatenaState extends State<_AmiciCatena> {
  late final _classifica = widget.gioco.account.acc('catena-amici', widget.sfida.toJson());

  @override
  Widget build(BuildContext context) {
    final mio = Modi(widget.gioco.progressi).puntiCatena(widget.sfida);
    return FutureBuilder<(Map<String, dynamic>?, String?)>(
      future: _classifica,
      builder: (c, snap) {
        final dati = snap.data?.$1;
        // Ieri, server vecchio o rete assente: conserva l'esito personale
        // senza mostrare confronti con una sfida differente.
        if (!widget.sfida.corrisponde(dati)) return const SizedBox.shrink();
        final amici = [for (final x in dati?['amici'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
        if (amici.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(tr('Quando i tuoi amici giocano la catena di oggi, qui vedi i loro punti.'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 12.5)),
          );
        }
        final righe = [...amici, {'nick': 'Tu', 'record': mio, 'io': true}]..sort((a, b) => (b['record'] as num).compareTo(a['record'] as num));
        return Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
          child: Column(children: [
            Text(tr('Amici · catena di oggi'), style: TextStyle(color: kOro, fontWeight: FontWeight.w700)),
            for (final (i, x) in righe.take(8).indexed)
              Row(children: [
                SizedBox(width: 24, child: Text('${i + 1}.', style: const TextStyle(color: kSmorto))),
                Expanded(child: Text(x['io'] == true ? tr('Tu') : '@${x['nick']}', style: TextStyle(color: x['io'] == true ? kOroChiaro : kTesto))),
                Text('${x['record']}', style: const TextStyle(color: kTesto)),
              ]),
          ]),
        );
      },
    );
  }
}
