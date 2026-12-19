import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/effetti.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/sonoro_sblocco.dart';
import '../tema.dart';
import '../widget/orbi.dart';
import '../widget/sigillo_stellare.dart';

const _durata = Duration(seconds: 15);
const _giro = 2 * math.pi;
const _colori = [kOroChiaro, kViola, Color(0xFFFF9ACD)];

double faseOrbita(double t, double inizio, double fine) {
  final u = ((t - inizio) / (fine - inizio)).clamp(0.0, 1.0);
  return u * u * (3 - 2 * u);
}

// Il satellite successivo lascia l'orbita solo dopo l'accensione del precedente.
double _partenza(int g) => 6.85 + 1.55 * g;
double _rinascita(double t, int g) =>
    faseOrbita(t, _partenza(g) + .89, _partenza(g) + 1.52);

/// L'orologio appartiene alla Home. Nessuna rotta intermedia né fotogramma video.
class SbloccoClassificata extends StatefulWidget {
  final String? percorso;
  final ValueChanged<String> concludi;
  final Widget Function(BuildContext, double?, VoidCallback) builder;
  const SbloccoClassificata(
      {super.key,
      required this.percorso,
      required this.concludi,
      required this.builder});
  @override
  State<SbloccoClassificata> createState() => _StatoClassificata();
}

class _StatoClassificata extends State<SbloccoClassificata>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _tempo = AnimationController(vsync: this, duration: _durata)
    ..addListener(_aptica)
    ..addStatusListener(_stato);
  late final _sonoro = SonoroSblocco(_tempo, 'orbite_classificata.mp3');
  bool _iniziata = false, _visibile = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final stato = WidgetsBinding.instance.lifecycleState;
    _visibile = stato == null || stato == AppLifecycleState.resumed;
  }

  // Segui la partitura anche in pausa. Nessun timer pendente dopo un salto
  // e nessuna raffica di impulsi se il dispositivo perde fotogrammi.
  double _precedente = 0;
  void _aptica() {
    final t = _tempo.value * _durata.inSeconds;
    final prima = _precedente;
    _precedente = t;
    if (!_tempo.isAnimating || !_visibile || t <= prima || t - prima > .25)
      return;
    for (final (istante, forza) in const [
      (8.37, 1),
      (9.92, 1),
      (11.47, 2),
      (12.39, 3)
    ]) {
      if (prima < istante && t >= istante) Effetti.vibra(forza);
    }
  }

  void _stato(AnimationStatus stato) {
    final percorso = widget.percorso;
    if (stato != AnimationStatus.completed || percorso == null) return;
    _sonoro.termina();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.percorso == percorso) widget.concludi(percorso);
    });
  }

  void _allinea() {
    if (widget.percorso == null || _tempo.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      _tempo.value = 1;
      return;
    }
    final attiva = _visibile &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) != false;
    if (attiva && !_tempo.isAnimating) {
      _tempo.forward();
      if (!_iniziata) {
        _iniziata = true;
        unawaited(_sonoro.avvia());
      } else {
        _sonoro.primoPiano(true);
      }
    } else if (!attiva && _tempo.isAnimating) {
      _tempo.stop();
      _sonoro.primoPiano(false);
    }
  }

  @override
  void didUpdateWidget(SbloccoClassificata old) {
    super.didUpdateWidget(old);
    if (old.percorso != widget.percorso) {
      _sonoro.termina();
      _tempo.reset();
      _precedente = 0;
      _iniziata = false;
      _allinea();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _allinea();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visibile = state == AppLifecycleState.resumed;
    _allinea();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sonoro.termina();
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _tempo,
      builder: (context, _) {
        final percorso = widget.percorso;
        return widget.builder(
            context, percorso == null ? null : _tempo.value * _durata.inSeconds,
            () {
          if (mounted &&
              percorso != null &&
              widget.percorso == percorso &&
              !_tempo.isCompleted) {
            _tempo.value = 1;
          }
        });
      });
}

class OrbeInFormazione extends StatelessWidget {
  final double? tempo;
  final int gruppo;
  final bool evoluta;
  final String scena;
  final Emblema segno;
  final Color colore;
  final String? medaglione;
  const OrbeInFormazione(
      {super.key,
      this.medaglione,
      required this.tempo,
      required this.gruppo,
      required this.evoluta,
      required this.scena,
      required this.segno,
      required this.colore});

  @override
  Widget build(BuildContext context) {
    final t = tempo;
    final nuova = t == null ? (evoluta ? 1.0 : 0.0) : _rinascita(t, gruppo);
    if (nuova > 0) {
      return Transform.scale(
          scale: nuova,
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: OrbGioca(
                  dimensione: 68,
                  onTap: null,
                  soloSfera: true,
                  simbolo: medaglione != null ? null : segno,
                  colore: medaglione != null ? null : colore,
                  trama: medaglione ?? kImgArte(scena))));
    }
    final globo = MedaglioneHome(
        lato: 76,
        scena: scena,
        segno: segno,
        colore: colore,
        medaglione: medaglione);
    if (t == null) return Center(child: globo);
    final locale = t - gruppo * .13;
    if (locale < 1.25) {
      final battito = math.sin(math.max(0, locale) / .64 * math.pi);
      return Transform.scale(
          scale: 1 + .14 * battito * battito, child: Center(child: globo));
    }
    final u = faseOrbita(locale, 1.25, 2.67);
    if (u == 1) return const SizedBox.shrink();
    return Center(
        child: SizedBox.square(
            dimension: 76,
            child: Stack(clipBehavior: Clip.none, children: [
              for (var i = 0; i < 6; i++)
                Transform.translate(
                    offset:
                        Offset.fromDirection(_angolo(i), u * (31 + i % 3 * 6)),
                    child: Transform.rotate(
                        angle: u * (i.isEven ? .39 : -.45),
                        child: Opacity(
                            opacity: 1 - faseOrbita(u, .52, 1),
                            child: ClipPath(
                                clipper: _Spicchio(i), child: globo)))),
            ])));
  }
}

double _angolo(int i) => (i + .5) * _giro / 6 - math.pi / 2;

class _Spicchio extends CustomClipper<Path> {
  final int i;
  const _Spicchio(this.i);
  @override
  Path getClip(Size size) {
    final c = size.center(Offset.zero);
    return Path()
      ..moveTo(c.dx, c.dy)
      ..arcTo(Rect.fromCircle(center: c, radius: size.width),
          _angolo(i) - _giro / 12, _giro / 6, false)
      ..close();
  }

  @override
  bool shouldReclip(_Spicchio old) => i != old.i;
}

// Il fuoco si posa sulla parola alla nota di arpa della partitura.
double fuocoSulTitolo(double t) => faseOrbita(t, 12.39, 13.64);

/// I tre sigilli degli accessi Modalità compaiono solo nella scena di sblocco.
/// Un solo orologio e un solo canvas, senza widget o controller per satellite.
class OrbiteClassificate extends CustomPainter {
  final double t;
  final GlobalKey campo, orbe, titolo;
  OrbiteClassificate(this.t, this.campo, this.orbe, this.titolo);
  static const _sigilli = [Emblema.arena, Emblema.atlante, Emblema.festa];

  // I centri partono in fila dove si è spento il selettore. Si dispongono
  // prima a ventaglio e poi a 120° sulla stessa ellisse inclinata.
  Offset _traccia(Offset c, Offset sede, double r, double tempo, int g) {
    final salita = faseOrbita(tempo, 2.12 + g * .16, 4.65 + g * .16);
    final dt = math.max(0.0, tempo - 3.75);
    final giro = dt * dt * 1.76 / (dt + 1.25);
    final apertura = 1 + faseOrbita(tempo, 2.8, 4.9);
    final a = math.pi / 2 + (1 - g) * math.pi / 3 * apertura + giro;
    final x = math.cos(a);
    final ellisse = Offset(x, .63 * math.sin(a) - .17 * x);
    final orbita = Offset.lerp(sede, c + ellisse * r, salita)!;
    final attrazione = faseOrbita(tempo, _partenza(g), _partenza(g) + 1.52);
    return Offset.lerp(orbita, c, attrazione)!;
  }

  void _satellite(Canvas canvas, Offset p, double r, int g) {
    if (r < .25) return;
    final col = _colori[g];
    final disco = Rect.fromCircle(center: p, radius: r);
    final alone = Rect.fromCircle(center: p, radius: r * 1.5);
    canvas.drawOval(
        alone,
        Paint()
          ..shader = RadialGradient(
              colors: [col.withValues(alpha: .50), col.withValues(alpha: 0)],
              stops: const [.55, 1]).createShader(alone));
    canvas.drawOval(
        disco,
        Paint()
          ..shader = RadialGradient(
              center: const Alignment(-.31, -.38),
              radius: .82,
              colors: [
                Color.lerp(col, const Color(0xFF191232), .47)!,
                const Color(0xFF191232),
                const Color(0xFF09071B),
                col,
              ],
              stops: const [
                0,
                .50,
                .72,
                1
              ]).createShader(disco));
    canvas.drawOval(
        disco,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .065
          ..shader = SweepGradient(colors: [
            col,
            Colors.white,
            col,
            const Color(0xFF765780),
            Colors.white,
            col,
          ]).createShader(disco));
    canvas.save();
    canvas.translate(p.dx - r * .68, p.dy - r * .68);
    Incisione(_sigilli[g], col).paint(canvas, Size.square(r * 1.36));
    canvas.restore();
    canvas.drawArc(
        disco.deflate(.13 * r),
        3.69,
        .74,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * .075
          ..color = const Color(0xCCFFFFFF));
  }

  void _volo(
      Canvas canvas, Size size, Offset c, double d, int g, int particelle) {
    final nascita = .68 + g * .31;
    final arrivo = _partenza(g) + 1.52;
    if (t <= nascita || t >= arrivo + .36) return;
    final colore = _colori[g];
    final r = math.min(29.0, math.min(size.width * .072, d * .106));
    final sede = Offset(
        size.width / 2 + (g - 1) * math.min(d * .41, size.width * .28),
        size.height - math.max(22.0, r * 1.55));
    final orbita = math.min(
        d * .585, math.min(size.width * .5 - r * 1.5, (c.dy - r) / .66));
    Offset punto(double tempo) => _traccia(c, sede, orbita, tempo, g);
    final p = punto(t);
    final crescita = faseOrbita(t, nascita, nascita + .82);
    final dissolvenza = faseOrbita(t, _partenza(g) + .43, arrivo);
    final fronte = (p.dy - c.dy) / d;
    final raggio = r * crescita * (1 - dissolvenza) * (1 + fronte * .28);
    final pennello = Paint()..strokeCap = StrokeCap.round;
    if (t > 2.12 && t < arrivo) {
      final tratti = particelle == 0 ? 5 : 16;
      var da = p;
      for (var i = 1; i <= tratti; i++) {
        final u = i / tratti;
        final a = punto(t - u * .37);
        canvas.drawLine(
            da,
            a,
            pennello
              ..strokeWidth = (1 - u) * 2.6 + .6
              ..color =
                  colore.withValues(alpha: (1 - u) * .79 * (1 - dissolvenza)));
        da = a;
      }
    }
    // Polvere che si stacca dal bordo, poi viene riassorbita dal nucleo.
    for (var i = 0; i < particelle; i++) {
      final u = (t * .84 + i * .61803) % 1;
      final luce = math.sin(math.pi * u) *
          crescita *
          (1 - faseOrbita(t, arrivo, arrivo + .34));
      final a = i * 2.39996 + t * .87;
      final scarto =
          r * (1 + .68 * u) * (1 - faseOrbita(t, arrivo - .64, arrivo + .22));
      final q = punto(t - .34 * u) + Offset.fromDirection(a, scarto);
      canvas.drawCircle(q, (.75 + i % 3 * .45) * luce,
          pennello..color = colore.withValues(alpha: luce));
    }
    _satellite(canvas, p, raggio, g);
    final onda = faseOrbita(t, arrivo - .18, arrivo + .36);
    if (onda > 0 && onda < 1) {
      canvas.drawCircle(
          c,
          d * .16 * onda,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 * (1 - onda)
            ..color = colore.withValues(alpha: math.sin(math.pi * onda) * .85));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final area = campo.currentContext?.findRenderObject() as RenderBox?;
    final centrale = orbe.currentContext?.findRenderObject() as RenderBox?;
    if (area == null ||
        centrale == null ||
        !centrale.hasSize ||
        centrale.size.isEmpty) return;
    Offset centroDi(RenderBox b) =>
        b.localToGlobal(b.size.center(Offset.zero), ancestor: area);
    final c = centroDi(centrale);
    final d = centrale.size.height / 1.12;
    final particelle = GraficaVfx.particelle(GraficaVfx.qualita.value) ~/ 3;
    for (var g = 0; g < 3; g++) {
      _volo(canvas, size, c, d, g, particelle);
    }
    if (t < 8.19 || t >= 13.64) return;
    final testo = titolo.currentContext?.findRenderObject() as RenderBox?;
    final fuocoTesto = testo == null || !testo.hasSize ? c : centroDi(testo);
    final nucleo = Offset.lerp(c, fuocoTesto, faseOrbita(t, 11.47, 12.18))!;
    final penna = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    // Ogni confluenza lascia una scintilla. Le tre luci si stringono sulla
    // parola nel breve silenzio che precede la nota di arpa.
    for (var g = 0; g < 3; g++) {
      final arrivo = _partenza(g) + 1.52;
      final forza = faseOrbita(t, arrivo - .18, arrivo) *
          (1 - faseOrbita(t, 12.12, 12.36));
      if (forza <= 0) continue;
      final r = d *
          .054 *
          faseOrbita(t, arrivo, arrivo + .35) *
          (1 - faseOrbita(t, 11.82, 12.18));
      final p = nucleo + Offset.fromDirection(t * 2.3 + g * _giro / 3, r);
      final alone = Rect.fromCircle(center: p, radius: d * .056 * forza);
      canvas.drawOval(
          alone,
          Paint()
            ..shader = RadialGradient(colors: [
              Colors.white,
              _colori[g],
              _colori[g].withValues(alpha: 0),
            ], stops: const [
              0,
              .18,
              1
            ]).createShader(alone));
    }
    // Dentro il disco: contrazione, un punto fermo, poi l'onda supera il testo.
    canvas.save();
    canvas
        .clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: d * .49)));
    final contrazione = faseOrbita(t, 11.66, 12.18);
    final rilascio = faseOrbita(t, 12.36, 13.32);
    final fuoco = fuocoSulTitolo(t);
    final intensita = contrazione * (1 - faseOrbita(t, 12.55, 13.35));
    if (intensita > 0) {
      final impulso = math.sin(math.pi * rilascio);
      final r = d * (.013 + .13 * impulso);
      final alone = Rect.fromCircle(center: nucleo, radius: r);
      canvas.drawOval(
          alone,
          Paint()
            ..shader = RadialGradient(colors: [
              Colors.white.withValues(alpha: .87 * intensita),
              kOroChiaro.withValues(alpha: .53 * intensita),
              const Color(0x00FFAA58),
            ], stops: const [
              0,
              .16,
              1
            ]).createShader(alone));
      if (impulso > .001) {
        final bagliore = Rect.fromCenter(
            center: nucleo, width: d * .90 * impulso, height: d * .019);
        canvas.drawOval(
            bagliore,
            Paint()
              ..shader = RadialGradient(colors: [
                Colors.white.withValues(alpha: .85 * intensita),
                const Color(0x00FFE4A9),
              ]).createShader(
                  Rect.fromCircle(center: nucleo, radius: bagliore.width / 2)));
      }
    }
    final onda = faseOrbita(t, 12.37, 13.51);
    if (onda > 0 && onda < 1) {
      final r = d * (.018 + .54 * math.sqrt(onda));
      final anello = Rect.fromCircle(center: nucleo, radius: r);
      canvas.drawCircle(
          nucleo,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1 + 1.4 * (1 - onda)
            ..shader = SweepGradient(
                    colors: [kOroChiaro, kViola, kOroChiaro]
                        .map((col) => col.withValues(alpha: .53 * (1 - onda)))
                        .toList())
                .createShader(anello));
      for (var i = 0; i < particelle * 2; i++) {
        final a = i * 2.39996;
        final distanza = d * (.03 + (.29 + i % 7 * .036) * math.sqrt(onda));
        final punto = nucleo + Offset.fromDirection(a, distanza);
        final coda = punto - Offset.fromDirection(a, (1 - onda) * (2 + i % 5));
        canvas.drawLine(
            coda,
            punto,
            penna
              ..strokeWidth = .7 + i % 3 * .28
              ..color = kOroChiaro.withValues(alpha: (1 - fuoco) * .75));
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(OrbiteClassificate old) =>
      t != old.t || old.campo != campo;
}
