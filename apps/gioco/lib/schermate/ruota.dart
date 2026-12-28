import '../widget/scultura_3d.dart';
import '../servizi/qualita_vfx.dart';
import '../widget/sigillo_stellare.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/services.dart' show rootBundle;
import '../servizi/grafica_nuova.dart';
import '../widget/icona_ricompensa.dart';
import '../widget/collezione_3d.dart';
import 'package:flutter/material.dart';
import '../servizi/giri_ruota.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/premio_laterale.dart';
import '../servizi/lingua.dart';

/// Un premio della ruota: peso = probabilità relativa.
class PremioRuota {
  final String _nome;
  String get nome => tr(_nome);
  final int peso;
  final Color colore;
  final void Function(Progressi p) dai;
  final bool raro;
  const PremioRuota(this._nome, this.peso, this.colore, this.dai, {this.raro = false});
}

final premiRuota = <PremioRuota>[
  PremioRuota('20 monete', 30, const Color(0xFF3B3470), (p) => p.monete += 20),
  PremioRuota('1 gettone', 18, const Color(0xFF2A5470), (p) => p.gettoni += 1),
  PremioRuota('50 monete', 18, const Color(0xFF4B3A7A), (p) => p.monete += 50),
  PremioRuota('1 scudo', 12, const Color(0xFF2F6050), (p) => p.scudi += 1),
  PremioRuota('100 monete', 10, const Color(0xFF6A3E6E), (p) => p.monete += 100),
  PremioRuota('3 gettoni', 7, const Color(0xFF2A4C80), (p) => p.gettoni += 3),
  PremioRuota('300 monete', 4, const Color(0xFF8A5A2A), (p) => p.monete += 300, raro: true),
  PremioRuota('Cornice Galassia', 1, const Color(0xFFB0306E), (p) {
    if (!p.posseduti.add('galassia')) p.monete += 500;
  }, raro: true),
];

/// Elenco «premio X%» per ogni spicchio (stessi pesi di eco/config.js sul server).
String probabilitaRuota() {
  final totale = premiRuota.fold<int>(0, (a, p) => a + p.peso);
  return premiRuota.map((p) {
    final pc = p.peso * 100 / totale;
    final testo = pc == pc.roundToDouble() ? pc.round().toString() : pc.toStringAsFixed(1);
    return '${p.nome} $testo%';
  }).join(' · ');
}

/// Ruota delle stelle: un giro gratis al giorno guardando un video, oppure 50 monete.
class SchermataRuota extends StatefulWidget {
  final Gioco gioco;
  const SchermataRuota({super.key, required this.gioco});
  @override
  State<SchermataRuota> createState() => _SchermataRuotaState();
}

class _SchermataRuotaState extends State<SchermataRuota> with SingleTickerProviderStateMixin {
  static const _immagineRuota = 'assets/grafica/arte/ruota_astrale.webp';
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  double _da = 0, _a = 0;
  bool _gira = false;
  String? _esito;
  int? _vinto;
  bool _errore = false;
  final _rnd = math.Random();

  bool get _riduci => MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context) || GraficaVfx.qualita.value == QualitaVfx.eco;

  Progressi get _p => widget.gioco.progressi;
  late final _giri = GiriRuota(widget.gioco);
  static final _premi = [for (final premio in premiRuota) premio.dai];
  /// Con «Guadagni» acceso il giro del giorno si sblocca con un video; spento, è gratis e basta.
  bool get _conVideo => widget.gioco.pubblicita.regole.value.guadagni;
  bool get _gratisOggi => _p.ruotaGiorno != Progressi.giorno(DateTime.now());

  // Non promettere il video se è stato disabilitato o se il limite è già esaurito.
  String? get _bloccoVideo {
    if (!_conVideo || !_gratisOggi) return null;
    final regole = widget.gioco.pubblicita.regole.value;
    if (!regole.premioRuota || !regole.videoAttivi) return tr('Video non disponibile ora. Riprova tra poco.');
    if (!widget.gioco.videoDisponibile) return tr('Per oggi hai visto tutti i video. Torna domani!');
    return null;
  }

  bool get _giroDisponibile => _gratisOggi && _bloccoVideo == null;

  void _aggiornaRegole() => setState(() {});

  /// Grafica nuova degli spicchi (moneta, gettone, scudo, cornice): caricate una volta per il pittore.
  Map<String, ui.Image> _immagini = const {};

  @override
  void initState() {
    super.initState();
    widget.gioco.pubblicita.regole.addListener(_aggiornaRegole);
    _caricaImmagini();
    if (_giri.inAttesa) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _giri.inAttesa) _giro(recupero: true);
      });
    }
  }

  Future<void> _caricaImmagini() async {
    final trovate = <String, ui.Image>{};
    for (final p in _Ruota.percorsi) {
      if (!mounted) break;
      if (!GraficaNuova.c(p)) continue;
      try {
        final dati = await rootBundle.load(p);
        final codec = await ui.instantiateImageCodec(dati.buffer.asUint8List());
        try {
          trovate[p] = (await codec.getNextFrame()).image;
        } finally {
          codec.dispose();
        }
      } catch (_) {/* resta il disegno di prima */}
    }
    if (!mounted) {
      for (final immagine in trovate.values) {
        immagine.dispose();
      }
    } else if (trovate.isNotEmpty) {
      setState(() => _immagini = trovate);
    }
  }

  @override
  void dispose() {
    widget.gioco.pubblicita.regole.removeListener(_aggiornaRegole);
    _c.dispose();
    for (final i in _immagini.values) {
      i.dispose();
    }
    super.dispose();
  }

  int _estrai() {
    final tot = premiRuota.fold<int>(0, (s, x) => s + x.peso);
    var r = _rnd.nextInt(tot);
    for (var i = 0; i < premiRuota.length; i++) {
      r -= premiRuota[i].peso;
      if (r < 0) return i;
    }
    return 0;
  }

  Future<void> _giro({bool gratis = false, bool recupero = false}) async {
    if (_gira || recupero != _giri.inAttesa) return;
    if (!recupero && (gratis ? !_giroDisponibile : _p.monete < 50)) return;
    setState(() { _gira = true; _errore = false; _esito = null; _vinto = null; });
    final profilo = _giri.profilo;
    if (gratis) {
      // il video può non essere pronto: mai restare muti, dillo e lascia riprovare
      var visto = false;
      final g = widget.gioco;
      // «Guadagni» spento: il giro del giorno è gratis senza video (niente pubblicità nel gioco)
      if (!_conVideo) {
        visto = true;
      } else {
        try {
          visto = await g.guardaVideoPremio();
        } catch (_) { /* Il ramo successivo mostra il messaggio di video non disponibile. */ }
      }
      if (!visto) {
        if (mounted) setState(() { _gira = false; _errore = true; _esito = tr('Video non disponibile ora. Riprova tra poco.'); });
        return;
      }
      if (!mounted) return;
    }
    RispostaRuota risultato;
    try {
      if (_giri.profilo != profilo) {
        risultato = (esito: null, errore: tr('Ruota non disponibile.'));
      } else {
        risultato = recupero
            ? await _giri.recupera(_premi)
            : await _giri.gira(gratis: gratis, estrai: _estrai, premi: _premi);
      }
    } catch (_) {
      risultato = (esito: null, errore: tr('Ruota non raggiungibile. Riprova.'));
    }
    if (!mounted) return;
    final esito = risultato.esito;
    if (esito == null || profilo != _giri.profilo) {
      setState(() {
        _gira = false;
        _errore = true;
        _esito = risultato.errore ?? tr('Ruota non disponibile.');
      });
      return;
    }
    final i = esito.indice;
    final spicchio = 2 * math.pi / premiRuota.length;
    // la freccia è in alto: porta il centro dello spicchio i sotto la freccia, più 5 giri
    final base = _a % (2 * math.pi);
    final meta = -(i * spicchio + spicchio / 2);
    var delta = meta - base;
    while (delta < 0) {
      delta += 2 * math.pi;
    }
    // «Riduci movimento» del telefono: un solo giro breve invece di cinque
    final riduci = _riduci;
    _c.duration = riduci ? const Duration(milliseconds: 700) : const Duration(milliseconds: 4200);
    setState(() {
      _gira = true;
      _esito = null;
      _da = _a;
      _a = _a + delta + (riduci ? 0 : 5) * 2 * math.pi;
    });
    Effetti.vibra(1);
    await _c.forward(from: 0);
    final premio = premiRuota[i];
    if (!mounted || profilo != _giri.profilo) {
      if (mounted) setState(() => _gira = false);
      return;
    }
    final compensazione = esito.compensazione;
    final descrizione = compensazione > 0 ? tr('{compensazione} monete · cornice già posseduta', {'compensazione': compensazione}) : premio.nome;
    try {
      await _giri.mostrato(esito);
    } catch (_) {
      // La ricevuta è già salvata. Anche al rientro si mostrerà solo l'esito.
    }
    if (!mounted || profilo != _giri.profilo) {
      if (mounted) setState(() => _gira = false);
      return;
    }
    Effetti.suono(premio.raro ? 'raro' : 'moneta');
    Effetti.vibra(premio.raro ? 3 : 2);
    setState(() {
      _gira = false;
      _esito = descrizione;
      _vinto = i;
    });
    if (premio.raro) PremioLaterale.mostra(context, titolo: tr('Premio raro!'), testo: descrizione, icona: Icons.auto_awesome);
  }

  @override
  Widget build(BuildContext context) => PopScope(canPop: !_gira, child: Scaffold(
        backgroundColor: const Color(0xFF09071C),
        body: Cosmo(scena: 'affinity_universo',
          intensitaNebulosa: .58,
          accento: const Color(0xFF9B64E9),
          child: SafeArea(
            child: LayoutBuilder(builder: (context, constraints) {
              final altezza = (constraints.maxHeight * .53).clamp(220.0, 390.0);
              final lato = math.min(math.max(0.0, constraints.maxWidth - 28), altezza).toDouble();
              return SingleChildScrollView(child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: TestataScena(arte: 'ruota', child: Row(children: [
                    IconButton(tooltip: tr('Indietro'), onPressed: _gira ? null : () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded, color: kOroChiaro)),
                    Expanded(child: Semantics(header: true, child: ParoleIntere(tr('Ruota delle stelle'), righe: 2,
                      allineamento: TextAlign.start, stile: serif(24, color: kAvorio).copyWith(height: 1.04)))),
                    const SizedBox(width: 8),
                    Monete(_p.monete, dimensione: 15),
                    const SizedBox(width: 6),
                  ])),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(color: const Color(0xD710112B),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _giroDisponibile ? const Color(0x665DF4FF) : kBordoOro)),
                  child: Text(_bloccoVideo ?? (_conVideo ? (_gratisOggi ? tr('Giro con video disponibile') : tr('Prossimo giro con video domani'))
                    : (_gratisOggi ? tr('Giro gratuito disponibile') : tr('Prossimo giro gratuito domani'))),
                  textAlign: TextAlign.center, style: TextStyle(color: _giroDisponibile ? kCiano : kOroChiaro, fontSize: 13, fontWeight: FontWeight.w600))),
                SizedBox(height: lato + 38,
                  child: Center(
                    child: SizedBox(
                      width: lato + 20, height: lato + 38,
                      child: RepaintBoundary(child: Stack(alignment: Alignment.topCenter, children: [
                        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                          shape: BoxShape.circle, gradient: RadialGradient(
                            colors: [Colors.transparent, _vinto != null ? const Color(0x88FFBE5A)
                              : const Color(0x736D54D3), Colors.transparent],
                            stops: const [.72, .89, 1])))),
                        Positioned(
                          top: 20,
                          child: AnimatedBuilder(
                            animation: _c,
                            // Il GLB è frontale e immobile. Il disco e le incisioni usano
                            // la stessa rotazione e lo stesso centro, anche nel ripiego 2D.
                            child: SizedBox.square(
                              dimension: lato,
                              child: Scultura3D(
                                percorso: _immagineRuota,
                                stile: Stile3D.ruota,
                                alternativa: Image.asset(_immagineRuota, width: lato, height: lato),
                              ),
                            ),
                            builder: (_, child) {
                              final angolo = _da + (_a-_da)*Curves.easeOutCubic.transform(_c.value);
                              return CustomPaint(foregroundPainter:_Ruota(_vinto,angolo,_immagini),
                                child:Transform.rotate(angle:angolo,child:child));
                            },
                          ),
                        ),
                        if (!_riduci) Positioned.fill(
                          child: IgnorePointer(
                            child: AnimatedBuilder(
                              animation: _c,
                              builder: (_, __) => CustomPaint(painter: _ScintilleRuota(_gira ? _c.value : 0)),
                            ),
                          ),
                        ),
                        if (!_gira)
                          const PositionedDirectional(top: 0, end: 0, child: PulsanteModello3D(percorso: _immagineRuota)),
                        AnimatedBuilder(animation: _c,
                          child: const CustomPaint(size: Size(40, 50), painter: _PuntaRuota()),
                          builder: (context, child) {
                            final angolo = _da + (_a - _da) * Curves.easeOutCubic.transform(_c.value);
                            final scatto = _gira && !_riduci
                                ? math.sin(angolo * premiRuota.length) * .19 * (1 - _c.value) : 0.0;
                            return Transform.rotate(angle: scatto, alignment: const Alignment(0, -.62), child: child);
                          }),
                      ])),
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  duration: _riduci ? Duration.zero : const Duration(milliseconds: 320),
                  child: _esito == null
                    ? Container(
                        key: const ValueKey('invito'),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        child: Text(_gira ? tr('Ruota in movimento…') : tr('Scegli come girare la ruota'),
                          style: TextStyle(color: Color(0xFFC9BDEB), fontSize: 14, fontStyle: FontStyle.italic)),
                      )
                    : Container(
                        key: ValueKey(_esito),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(24),
                          color: const Color(0xCC2B2049), border: Border.all(color: kOroChiaro),
                          boxShadow: _riduci || _errore ? null : const [BoxShadow(color: Color(0x44FFC95D), blurRadius: 16)]),
                        child: Semantics(liveRegion: true, child: Text(_errore ? '$_esito' : tr('HAI VINTO  {esito}', {'esito': _esito}), textAlign: TextAlign.center, style: serif(_errore ? 15 : 19, color: const Color(0xFFFFE7A8)))),
                      ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _giri.inAttesa && !_gira
                      ? _AzioneRuota(
                          icona: Icons.refresh_rounded,
                          titolo: tr('Verifica il giro precedente'),
                          dettaglio: tr('Riprova'),
                          evidenza: true,
                          onTap: () => _giro(recupero: true),
                        )
                      : Row(children: [
                    Expanded(child: _AzioneRuota(
                      icona: _conVideo ? Icons.play_circle_fill_rounded : Icons.card_giftcard_rounded,
                      titolo: _gratisOggi ? tr('GIRO GRATUITO') : tr('GIÀ USATO'),
                      dettaglio: _bloccoVideo != null ? tr('Non disponibile') : _gratisOggi ? (_conVideo ? tr('Guarda un breve video') : tr('Una volta al giorno')) : tr('Torna domani'),
                      evidenza: _giroDisponibile,
                      onTap: _giroDisponibile && !_gira ? () => _giro(gratis: true) : null,
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: _AzioneRuota(
                      icona: Icons.auto_awesome_rounded,
                      titolo: tr('Costo: 50 monete'),
                      dettaglio: _p.monete >= 50 ? tr('Gira ancora') : tr('Monete insufficienti'),
                      evidenza: !_gratisOggi && _p.monete >= 50,
                      onTap: !_gira && _p.monete >= 50 ? () => _giro(gratis: false) : null,
                    )),
                  ]),
                ),
                // Apple 3.1.1 e Google Play: le probabilità vanno mostrate prima di girare solo se il giro a
                // pagamento si può avere con soldi veri (monete comprate in euro), cioè con «Guadagni» acceso.
                // Spento (oggi) le monete si guadagnano solo giocando: niente scritta (richiesta di Andrei, 13/12).
                if (_conVideo)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Text(tr('Probabilità di ogni premio: {elenco}', {'elenco': probabilitaRuota()}),
                      textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 11.5)),
                  )
                else
                  const SizedBox(height: 18),
              ])));
            }),
          ),
        ),
      ));
}

class _AzioneRuota extends StatelessWidget {
  final IconData icona;
  final String titolo, dettaglio;
  final bool evidenza;
  final VoidCallback? onTap;
  const _AzioneRuota({required this.icona, required this.titolo, required this.dettaglio, required this.evidenza, this.onTap});
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? .72 : 1,
    child: Material(
      color: evidenza ? const Color(0xFFF6CE83) : const Color(0xFF1B1F3E),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: evidenza ? const [Color(0xFFFFF0C8), Color(0xFFF6CE83), Color(0xFFE2A95F)] : const [Color(0xFF262B4C), Color(0xFF171B38)]),
            border: Border.all(color: evidenza ? const Color(0xFFFFE8B4) : kFiletto),
            boxShadow: evidenza && onTap != null && GraficaVfx.qualita.value != QualitaVfx.eco ? const [BoxShadow(color: Color(0x35FFC95D), blurRadius: 11)] : null),
          child: Row(children: [
            if (MediaQuery.sizeOf(context).width > 370 && MediaQuery.textScalerOf(context).scale(12) < 15) ...[
              Icon(icona, color: evidenza ? const Color(0xFF2A1A2E) : kOroVivo, size: 27),
              const SizedBox(width: 8),
            ],
            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(titolo, style: TextStyle(color: evidenza ? const Color(0xFF23172A) : kTesto, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .3)),
              const SizedBox(height: 2),
              Text(dettaglio,
                style: TextStyle(color: evidenza ? const Color(0xFF45304A) : kSmorto, fontSize: Scala.minima)),
            ])),
          ]),
        ),
      ),
    ),
  );
}

class _PuntaRuota extends CustomPainter {
  const _PuntaRuota();
  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2, y = size.height;
    final gemma = Path()..moveTo(x, 2)..lineTo(size.width-5, y * .32)
      ..lineTo(x, y-2)..lineTo(5, y * .32)..close();
    canvas.drawShadow(gemma, const Color(0xFF07051B), 5, false);
    canvas.drawPath(gemma, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Colors.white, kCiano, Color(0xFF7141BE), Color(0xFFFFCD91)]).createShader(Offset.zero & size));
    canvas.drawPath(gemma, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = kOroChiaro);
    canvas.drawPath(Path()..moveTo(x, 4)..lineTo(x-3, y*.34)..lineTo(x, y-5)..lineTo(x+4, y*.34)..close(),
      Paint()..color = const Color(0xCCFFF4D1));
  }
  @override
  bool shouldRepaint(_PuntaRuota old) => false;
}

class _Ruota extends CustomPainter {
  final int? vinto;
  final double rotazione;
  final Map<String, ui.Image> immagini;
  const _Ruota(this.vinto,this.rotazione,this.immagini);

  static const _cornice = 'assets/grafica/cornici/cornice_galassia.png';
  static final percorsi = [
    percorsoRicompensa(Bottino.moneta), percorsoRicompensa(Bottino.gettone),
    percorsoRicompensa(Bottino.scudo), _cornice,
  ];

  /// L'immagine nuova dello spicchio i (stesso ordine di premiRuota), se è stata caricata.
  ui.Image? _figura(int i) => immagini[switch (i) {
        1 || 5 => percorsoRicompensa(Bottino.gettone),
        3 => percorsoRicompensa(Bottino.scudo),
        7 => _cornice,
        _ => percorsoRicompensa(Bottino.moneta),
      }];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.shortestSide / 2;
    final n = premiRuota.length, sp = 2 * math.pi / n;
    final rim = Paint()..style = PaintingStyle.stroke..strokeWidth = r * .013
      ..shader = const SweepGradient(colors: [kOro, Colors.white, kCiano, kViola, kOro])
          .createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r * .94, rim);
    for (var i = 0; i < n; i++) {
      final edge = i * sp + rotazione;
      final ray = Offset(math.sin(edge), -math.cos(edge));
      canvas.drawLine(c + ray * (r * .26), c + ray * (r * .94),
          Paint()..color = kOro.withValues(alpha: .8)..strokeWidth = 1.2);
      canvas.drawCircle(c + ray * (r * .94), r * .017, Paint()..color = kOroChiaro);
      final angle = (i + .5) * sp + rotazione;
      if (vinto == i) {
        final arco = Rect.fromCircle(center: c, radius: r * .93);
        final fetta = Path()..moveTo(c.dx,c.dy)..arcTo(arco,i*sp-math.pi/2+rotazione,sp,false)..close();
        canvas.drawPath(fetta, Paint()..color = const Color(0x55FFD663));
        canvas.drawPath(fetta, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = kOroChiaro);
      }
      final centro = c + Offset(math.sin(angle), -math.cos(angle)) * (r * .54);
      final lato = r * .30;
      canvas.save();
      canvas.translate(centro.dx - lato / 2, centro.dy - lato / 2);
      final sigillo = switch (i) {
        1 || 5 => const Incisione(Emblema.biglietto, kCiano),
        3 => const Incisione(Emblema.scudo, Color(0xFF80E4BF)),
        7 => const Incisione(Emblema.cornice, Color(0xFFE2A7FF)),
        _ => null,
      };
      if (_figura(i) case final img?) {
        // grafica nuova: un filo più grande, le immagini dipinte hanno margine trasparente
        final dentro = Rect.fromLTWH(-lato * .12, -lato * .12, lato * 1.24, lato * 1.24);
        canvas.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dentro,
            Paint()..filterQuality = FilterQuality.medium);
      } else if (sigillo == null) {
        const MonetaCosmica().paint(canvas, Size.square(lato));
      } else {
        sigillo.paint(canvas, Size.square(lato));
      }
      canvas.restore();
      canvas.save();
      final casella = c + Offset(math.sin(angle),-math.cos(angle))*(r*.79);
      canvas.translate(casella.dx,casella.dy);
      final label = TextPainter(
        textDirection: TextDirection.ltr, textAlign: TextAlign.center, maxLines: 2,
        text: TextSpan(text: i == 7 ? String.fromCharCode(Icons.star_rounded.codePoint) : premiRuota[i].nome.split(' ').first, style: TextStyle(
          fontFamily: i == 7 ? Icons.star_rounded.fontFamily : 'AffinitySerif',
          fontFeatures: const [FontFeature.liningFigures()], fontWeight: i == 7 ? FontWeight.normal : FontWeight.bold, fontSize: r * .13,
          color: kOroChiaro, shadows: const [Shadow(color: Colors.black, blurRadius: 4)])),
      )..layout(maxWidth: r * .53);
      final rect = Rect.fromCenter(center: Offset.zero, width: label.width + 10, height: label.height + 4);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        Paint()..color = const Color(0xCA140D25));
      label.paint(canvas, Offset(-label.width / 2, -label.height / 2));
      label.dispose();
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Ruota old) => old.vinto != vinto || old.rotazione != rotazione || old.immagini != immagini;
}

/// Scintille che seguono il giro e si spengono all'atterraggio.
class _ScintilleRuota extends CustomPainter {
  final double t;
  const _ScintilleRuota(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final centro = size.center(Offset.zero);
    final intensita = math.sin(math.pi * t).clamp(0, 1).toDouble();
    final penna = Paint();
    for (var i = 0; i < 32; i++) {
      final angolo = i * 2.39996 + t * 9;
      final distanza = size.shortestSide * (.39 + (i * 17 % 42) / 420 + .025 * math.sin(t * 18 + i));
      final p = Offset(centro.dx + distanza * math.cos(angolo), centro.dy + distanza * math.sin(angolo));
      final r = (i % 5 == 0 ? 3.4 : 1.7) * intensita;
      final tinta = i.isEven ? kOroChiaro : kCiano;
      canvas.drawCircle(p, r * 2.8, penna..color = tinta.withValues(alpha: .07 * intensita));
      canvas.drawCircle(p, r * 1.7, penna..color = tinta.withValues(alpha: .18 * intensita));
      canvas.drawCircle(p, r, penna..color = tinta.withValues(alpha: .9 * intensita));
    }
  }
  @override
  bool shouldRepaint(_ScintilleRuota old) => old.t != t;
}
