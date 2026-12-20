import '../widget/modalita/campo_parola.dart';
import '../widget/modalita/fregi_mini.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../tema.dart';
import '../widget/tastiera.dart';
import '../widget/stato_vuoto.dart';
import 'partita.dart';
import 'avventura.dart' show SchermataSvela, temaDelCatalogo;
import 'filo.dart';
import 'bivio.dart';
import '../servizi/modi.dart';
import '../servizi/aspetto_remoto.dart';
import 'negozio.dart' show Intestazione;
import '../servizi/lingua.dart';
import '../servizi/categorie_nomi.dart';
import '../servizi/grafica_nuova.dart';

/// Parole del catalogo adatte ai minigiochi (una sola parola, conosciuta dal SASD), con il loro tema.
List<(String, String)> _parole(Gioco g) => [
      for (final e in g.catalogo.liberi)
        if (!e.parola.contains(' ') && (g.sasd.percentuali?.contiene(e.parola) ?? g.sasd.conosce(e.parola))) (e.parola, temaDelCatalogo(g, e) ?? 'Varie'),
    ];

/// Somiglianza 0..100 come la vede il giocatore (stessa scala delle percentuali del gioco).
double _sim(Gioco g, String a, String b) => g.sasd.valuta(g.perParola(a), b).percentuale ?? 0;

String _pct(double p) => formattaPct(p);

/// Salva il record del minigioco; restituisce true se è nuovo.
Future<bool> _salvaRecord(Gioco g, String gioco, int punti) async {
  final r = g.progressi.recordMini[gioco] ?? 0;
  if (punti > r) g.progressi.recordMini[gioco] = punti;
  await g.progressi.guadagna('minigioco', moneteMinigioco(gioco, punti));
  return punti > r;
}

/// Monete di una partita a un minigioco: un decimo dei punti (al massimo 60), doppie se è il minigioco del giorno.
int moneteMinigioco(String gioco, int punti) => math.min(60, punti ~/ 10) * MinigiocoDelGiorno.moltiplicatore(gioco);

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
  final bool record;
  final VoidCallback onAncora;
  final String gioco;
  const _Fine({required this.gioco, required this.titolo, required this.testo, required this.punti, required this.record, required this.onAncora});
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: TestataScena(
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
              Text(tr('+{punti} monete{testo}', {'punti': moneteMinigioco(gioco, punti), 'testo': MinigiocoDelGiorno.e(gioco) ? tr(' · ×2 minigioco del giorno') : ''}), textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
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
            if (_t.length < 24) _t += l;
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
/// (era 35%: con il motore del gioco quasi nessuna parola ci arrivava, QA 7/12).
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
  bool _fine = false, _record = false;

  bool _disponibile = true;
  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _nuova();
  }

  /// Catena del giorno (dicembre 2026): la stessa parola di partenza per tutti, per confrontarsi
  /// con gli amici; dopo la prima, «Ancora» fa una catena libera o riprova quella del giorno.
  bool _delGiorno = true;

  /// [buona]: la parola ha abbastanza vicine per fare almeno qualche anello (QA 7/12: con «tram» nessuna
  /// parola sensata arrivava alla soglia). Si prende la prima buona a partire da quella del giorno.
  static String parolaDelGiorno(List<(String, String)> p, DateTime giorno, {bool Function(String)? buona}) {
    final parole = [for (final x in p) x.$1]..sort();
    final n = DateTime.utc(giorno.year, giorno.month, giorno.day).difference(DateTime.utc(2026, 1, 1)).inDays;
    final i0 = (n * 7919) % parole.length;
    if (buona != null) {
      for (var k = 0; k < parole.length; k++) {
        final w = parole[(i0 + k * 37) % parole.length];
        if (buona(w)) return w;
      }
    }
    return parole[i0];
  }

  /// Almeno 3 parole del gioco legate oltre la soglia: la catena ha davvero dove andare.
  bool _buonaPartenza(List<(String, String)> p, String w) => p.where((x) => x.$1 != w && _sim(g, w, x.$1) >= _soglia).length >= 3;

  void _nuova() {
    _valutando = false;
    final p = _parole(g);
    if (p.isEmpty) {
      _disponibile = false;
      return;
    }
    final libere = [for (final x in p) x.$1]..shuffle(_rnd);
    _catena = [(_delGiorno
        ? parolaDelGiorno(p, DateTime.now(), buona: (w) => _buonaPartenza(p, w))
        : libere.firstWhere((w) => _buonaPartenza(p, w), orElse: () => libere.first), 100)];
    _resta = _secondi;
    _punti = 0;
    _fine = false;
    _msg = null;
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted) return;
      setState(() => _resta--);
      if (_resta <= 0) {
        t.cancel();
        final r = await _salvaRecord(g, 'catena', _punti);
        if (_delGiorno) await Modi(g.progressi).salvaCatenaOggi(_punti);
        if (mounted) setState(() {
          _fine = true;
          _record = r;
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
    final p = normalizza(w);
    if (!g.sasd.conosce(p)) return setState(() => _msg = tr('Non conosco «{p}»', {'p': p}));
    if (_catena.any((x) => x.$1 == p)) return setState(() => _msg = tr('«{p}» è già nella catena', {'p': p}));
    _valutando = true;
    final partita = _catena;
    final a = await g.valutaEnigma(g.perParola(_catena.last.$1), p);
    if (!identical(_catena, partita)) return;
    _valutando = false;
    if (!mounted || _fine || _resta <= 0) return;
    if (a.percentuale == null) { setState(() => _msg = tr('Percentuale non disponibile. Riprova.')); return; }
    final s = a.percentuale!;
    if (s < _soglia) {
      Effetti.vibra(1);
      return setState(() => _msg = tr('«{p}» è al {s} da «{last}»: serve almeno {soglia}', {'p': p, 's': _pct(s), 'last': _catena.last.$1, 'soglia': _pct(_soglia)}));
    }
    Effetti.suono('vicino');
    setState(() {
      _catena.add((p, s));
      _punti += 10 + (s ~/ 10) + _catena.length;
      _resta = math.min(_secondi, _resta + 3);
      _msg = tr('+{catena} · +3 secondi', {'catena': 10 + (s ~/ 10) + _catena.length});
    });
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
                                fontFeatures: const [FontFeature.tabularFigures()], fontSize: 18)),
                            ]),
                            Text(trN(_punti, '{n} punto', '{n} punti'), style: const TextStyle(fontSize: 17, fontFeatures: [FontFeature.tabularFigures()])),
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
                      record: _record,
                      onAncora: () => setState(() {
                        _delGiorno = false;
                        _nuova();
                      })),
                    if (_delGiorno)
                      Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
                        child: _PianoMini(padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(children: [
                            TextButton(onPressed: () => setState(_nuova),
                              child: Text(tr('Riprova la catena del giorno'), textAlign: TextAlign.center,
                                  style: const TextStyle(color: kOroChiaro))),
                            _AmiciCatena(gioco: g),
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
                          if (i == _catena.length - 1 && _msg != null)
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
  bool _fine = false, _record = false;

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
    _tema = temi[_rnd.nextInt(temi.length)];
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

  Future<void> _scegli(String w) async {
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
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    if (++_manche >= 10) {
      final r = await _salvaRecord(g, 'intruso', _punti);
      if (mounted) setState(() {
          _fine = true;
          _record = r;
        });
      return;
    }
    setState(_prossima);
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
                    testo: tr('{giuste} intrusi scovati su 10.', {'giuste': _giuste}),
                    punti: _punti,
                    record: _record,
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
                              ? const Color(0xFF1B1738)
                              : w == _intruso
                                  ? const Color(0xFF1F5A3A)
                                  : w == _scelta
                                      ? const Color(0xFF5A1F2A)
                                      : const Color(0xFF1B1738),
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
                    if (_scelta != null) _PianoMini(child: Text(tr('Le altre erano di «{tema}»', {'tema': nomeCategoria(_tema)}),
                      textAlign: TextAlign.center, style: const TextStyle(color: kCiano))),
                    ])),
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
  double _migliore = 0;
  bool _fine = false, _record = false, _chiusa = false;
  bool _disponibile = true;
  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _prossima();
  }

  /// Vicinanza che conta come «legame» per il ponte (stessa scala delle percentuali del gioco).
  static const _legame = 25.0;
  final _righe = <String, Map<String, double>>{};
  final _usate = <String>{};
  Map<String, double> _riga(List<(String, String)> p, String a) => _righe[a] ??= {for (final w in p) w.$1: _sim(g, a, w.$1)};

  /// Due parole lontane tra loro ma con almeno un ponte vero tra le parole del gioco
  /// (QA 7/12: coppie a caso come pettine/biscotto o forchetta/aeroporto non avevano nessun ponte sopra il 2–3%).
  (String, String)? _coppiaConPonte(List<(String, String)> p) {
    final ordine = [for (final x in p) x.$1]..shuffle(_rnd);
    for (final a in ordine.take(30)) {
      if (_usate.contains(a)) continue;
      final ra = _riga(p, a);
      final ponti = [for (final w in ordine) if (w != a && ra[w]! >= _legame) w];
      if (ponti.isEmpty) continue;
      for (final b in ordine) {
        if (b == a || _usate.contains(b) || ra[b]! >= _legame) continue;
        final rb = _riga(p, b);
        if (rb[a]! >= _legame) continue;
        if (ponti.any((w) => w != b && rb[w]! >= _legame)) return (a, b);
      }
    }
    return null;
  }

  void _prossima() {
    final p = _parole(g);
    if (p.length < 2) {
      _disponibile = false;
      return;
    }
    final c = _coppiaConPonte(p);
    if (c != null) {
      _a = c.$1;
      _b = c.$2;
    } else {
      // Una lingua con poche parole può non offrire alcuna coppia valida.
      // Evita di cercarla all'infinito senza modificare la soglia del gioco.
      final ordine = [for (final x in p) x.$1]..shuffle(_rnd);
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
    _tentativi = 0;
    _migliore = 0;
    _msg = _aehtra = null;
    _chiusa = false;
  }

  void _invia(String w) {
    if (_chiusa) return;
    final p = normalizza(w);
    if (!g.sasd.conosce(p)) return setState(() => _msg = tr('Non conosco «{p}»', {'p': p}));
    if (p == _a || p == _b) return setState(() => _msg = tr('Non vale usare le due parole!'));
    final sa = _sim(g, _a, p), sb = _sim(g, _b, p), v = math.min(sa, sb);
    _tentativi++;
    if (v > _migliore) _migliore = v;
    setState(() => _msg = tr('«{p}»: {sa} con {a}, {sb} con {b} → ponte {v}', {'p': p, 'sa': _pct(sa), 'a': _a, 'sb': _pct(sb), 'b': _b, 'v': _pct(v)}));
    if (_tentativi >= 3) _chiudi();
  }

  /// Il ponte di Surrexi e quanto vale: se lo raggiungi o lo superi, +10 punti.
  double _ponteAehtra = 0;
  bool get _bonusPonte => _aehtra != null && _migliore > 0 && _migliore >= _ponteAehtra;

  String get _messaggioPonte {
    if (_migliore == _ponteAehtra) {
      return _bonusPonte ? "${tr('In parità')} · +${tr('{n} punti', {'n': 10})}" : tr('In parità');
    }
    if (_bonusPonte) return tr('Hai fatto meglio di Surrexi: +10 punti!');
    return tr('Ti mancava {migliore} per arrivarci.', {'migliore': _pct(_ponteAehtra - _migliore)});
  }

  Future<void> _chiudi() async {
    if (_chiusa || _tentativi == 0) return;
    setState(() {
      _chiusa = true;
      _punti += (_migliore * 1.5).round();
      _aehtra = g.sasd.ponte(_a, _b);
      final x = _aehtra;
      _ponteAehtra = x == null ? 0 : math.min(_sim(g, _a, x), _sim(g, _b, x));
      if (_bonusPonte) _punti += 10;
    });
    await Future<void>.delayed(const Duration(milliseconds: 2600));
    if (!mounted) return;
    if (++_manche >= 5) {
      final r = await _salvaRecord(g, 'ponte', _punti);
      if (mounted) setState(() {
          _fine = true;
          _record = r;
        });
      return;
    }
    setState(_prossima);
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
                    record: _record,
                    onAncora: () => setState(() {
                          _usate.clear();
                          _manche = _punti = 0;
                          _fine = false;
                          _prossima();
                        }))
                : Column(children: [
                    Intestazione(gioco: g, titolo: tr('Ponte')),
                    Expanded(child: ListView(key: ValueKey(_manche), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), children: [
                    _ObiettivoMini(
                      stato: Text(tr('Ponte {manche} di 5 · {punti} punti · tentativo {tentativi}/3',
                        {'manche': _manche + 1, 'punti': _punti, 'tentativi': math.min(3, _tentativi + 1)})),
                      parole: LayoutBuilder(builder: (context, limiti) {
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
                      istruzioni: tr('Trova una parola vicina a tutte e due: vale la più bassa delle due percentuali.'),
                    ),
                    if (_msg != null || _migliore > 0 || (_chiusa && _aehtra != null)) ...[
                      const SizedBox(height: 12),
                      _PianoMini(child: Column(children: [
                          if (_msg != null) TestoAnnunciato(_msg!, textAlign: TextAlign.center, style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          if (_migliore > 0) Text(tr('Il tuo ponte migliore: {migliore}', {'migliore': _pct(_migliore)}), style: const TextStyle(color: kOro)),
                          if (_chiusa && _aehtra != null) ...[
                            Text(tr('Il ponte di Surrexi: «{aehtra}» · {ponteAehtra}', {'aehtra': _aehtra, 'ponteAehtra': _pct(_ponteAehtra)}), textAlign: TextAlign.center,
                                style: const TextStyle(color: kTesto, fontStyle: FontStyle.italic)),
                            Text(_messaggioPonte,
                                style: TextStyle(color: _bonusPonte ? const Color(0xFF7BE0A0) : kSmorto, fontSize: 13)),
                          ],
                      ])),
                    ],
                    ])),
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
  bool _controllato = false, _fine = false, _record = false;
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
    for (var tent = 0; tent < 30; tent++) {
      _centro = p[_rnd.nextInt(p.length)].$1;
      // 5 parole a distanze ben diverse: una vicina, alcune medie, una lontana
      final candidati = [for (final x in p) x.$1].where((w) => w != _centro).toList()..shuffle(_rnd);
      _vic = {for (final w in candidati) w: _sim(g, _centro, w)};
      candidati.sort((a, b) => _vic[b]!.compareTo(_vic[a]!));
      final scelte = <String>[];
      for (final w in candidati) {
        if (scelte.every((x) => (_vic[x]! - _vic[w]!).abs() >= _distanza)) scelte.add(w);
        if (scelte.length == 5) break;
      }
      if (tent == 29 && scelte.length < 5) {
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
      if (scelte.length == 5 || tent == 29) {
        _giusto = scelte;
        _parole5 = [...scelte]..shuffle(_rnd);
        break;
      }
    }
    _controllato = false;
  }

  // Stessa tolleranza per punti, colori, icone e annuncio accessibile.
  bool _corretta(int i) => (_vic[_parole5[i]]! - _vic[_giusto[i]]!).abs() < 2;

  Future<void> _controlla() async {
    if (_controllato || _fine) return;
    final giusti = List.generate(5, _corretta).where((ok) => ok).length;
    setState(() {
      _controllato = true;
      _punti += giusti * (20 + 2 * _manche) + (giusti == 5 ? 50 : 0);
    });
    Effetti.suono(giusti >= 4 ? 'trovata' : giusti >= 2 ? 'vicino' : 'freddo');
    annuncia(context, '${trN(giusti, '{n} posizione giusta su 5.', '{n} posizioni giuste su 5.')} ${tr('Ordine giusto: {giusto}', {'giusto': _giusto.join(', ')})}');
  }

  Future<void> _avanti() async {
    if (!_controllato || _fine || _manche >= 5) return;
    if (++_manche >= 5) {
      final r = await _salvaRecord(g, 'ordina', _punti);
      if (mounted) setState(() {
          _fine = true;
          _record = r;
        });
      return;
    }
    setState(_prossima);
  }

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
                    record: _record,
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
                                    ? const Color(0xFF1B1738)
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
                                  Icon(_corretta(i) ? Icons.check_rounded : Icons.close_rounded, size: 18,
                                    color: _corretta(i) ? const Color(0xFF8EE6B0) : const Color(0xFFFFBDBD)),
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
    if (j == null) {
      // build 685: qui si usciva in silenzio e il tasto sembrava non fare nulla
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
            content: Text(errore ?? tr('Il forziere non si apre adesso: riprova tra poco.')), backgroundColor: const Color(0xFF241C3A)));
      }
      return;
    }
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
  if (!context.mounted) return;
  Effetti.suono('moneta');
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: const Color(0xFF1C1838),
      title: Text(tr('Forziere del giorno'), textAlign: TextAlign.center, style: serif(22)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        if (GraficaNuova.se('assets/grafica/ricompense/scrigno_aperto.png') case final img?)
          Image.asset(img, width: 120, height: 120)
        else
          const Text('🧰', style: TextStyle(fontSize: 64)),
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
      final (testo, icona, pagina) = switch (id) {
        'filo' => (tr('Cinque parole legate da un tema nascosto: indovinalo prima che puoi.'), Icons.linear_scale_rounded, SchermataFilo(gioco: gioco)),
        'catena' => (tr('Catena del giorno: stessa parola di partenza per tutti. 60 secondi, ogni parola legata alla precedente.'), Icons.link, SchermataCatena(gioco: gioco)),
        'intruso' => (tr('5 parole, una non c\'entra. Più sei veloce, più punti.'), Icons.person_search_outlined, SchermataIntruso(gioco: gioco)),
        'ponte' => (tr('Una parola vicina a due parole lontane.'), Icons.alt_route, SchermataPonte(gioco: gioco)),
        'ordina' => (tr('Metti le parole in ordine di vicinanza.'), Icons.format_list_numbered, SchermataOrdina(gioco: gioco)),
        'svela' => (tr('Un\'immagine coperta e un indovinello: ogni parola vicina apre altre tessere.'), Icons.grid_view_rounded, SchermataSvela(gioco: gioco)),
        _ => throw StateError(id),
      };
      final oggi = MinigiocoDelGiorno.e(id);
      return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            clipBehavior: Clip.antiAlias,
            color: oggi ? const Color(0xF030223C) : const Color(0xE9181A34),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19),
                side: BorderSide(color: oggi ? kOro : const Color(0xFF484E7C))),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              leading: ExcludeSemantics(child: Container(
                width: 44, height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: oggi ? kOroChiaro : const Color(0xAA8CA4D4)),
                  image: DecorationImage(image: AssetImage(GraficaNuova.o(kImgArte('carta_$id'), kImgArte('lanterne'))), fit: BoxFit.cover),
                ),
                alignment: Alignment.bottomRight,
                child: DecoratedBox(
                  decoration: const BoxDecoration(color: Color(0xED15132E), borderRadius: BorderRadius.all(Radius.circular(9))),
                  child: Padding(padding: const EdgeInsets.all(3), child: Icon(icona, size: 16, color: oggi ? kOroChiaro : kCiano)),
                ),
              )),
              trailing: MediaQuery.sizeOf(context).width >= 380 && MediaQuery.textScalerOf(context).scale(13) < 16
                  ? const Icon(Icons.chevron_right_rounded, color: kOroChiaro) : null,
              title: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(titolo, style: serif(18, spacing: .03, color: oggi ? kOroChiaro : kTesto)),
                if (oggi) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: kOro, borderRadius: BorderRadius.circular(99)),
                    child: Text(tr('OGGI ×2'), style: TextStyle(color: Color(0xFF21132A), fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                ],
              ]),
              subtitle: Text('$testo${(r[id] ?? 0) > 0 ? '\n${tr('Record personale: {punti}', {'punti': r[id]!})}' : ''}', style: const TextStyle(color: kSmorto, fontSize: 13, height: 1.3)),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => pagina));
                if (context.mounted) (context as Element).markNeedsBuild();
              },
            ),
          ),
        );
    }
    return Scaffold(
      body: Cosmo(scena: 'lanterne', 
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: gioco, titolo: tr('Minigiochi')),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 20), children: [
                for (final id in disponibili) voce(id),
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
class _AmiciCatena extends StatelessWidget {
  final Gioco gioco;
  const _AmiciCatena({required this.gioco});

  @override
  Widget build(BuildContext context) {
    if (!gioco.account.registrato) return const SizedBox.shrink();
    final mio = Modi(gioco.progressi).catenaOggi;
    return FutureBuilder<(Map<String, dynamic>?, String?)>(
      future: gioco.account.acc('catena-amici'),
      builder: (c, snap) {
        if (snap.connectionState != ConnectionState.done) return const SizedBox.shrink();
        final amici = [for (final x in snap.data?.$1?['amici'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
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
