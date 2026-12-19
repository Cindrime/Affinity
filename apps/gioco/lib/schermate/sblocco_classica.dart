import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../servizi/sonoro_sblocco.dart';
import '../servizi/qualita_vfx.dart';
import '../tema.dart';
import '../widget/nascita_orbe.dart';
import '../servizi/lingua.dart';

/// La partita mostra questa scena dopo aver registrato la decima soluzione.
class SbloccoClassica extends StatefulWidget {
  static const durata = Duration(milliseconds: 10600);
  final List<String> parole;
  final VoidCallback onCerca, onHome, onRiepilogo;

  const SbloccoClassica(
      {super.key,
      required this.parole,
      required this.onCerca,
      required this.onHome,
      required this.onRiepilogo});

  @override
  State<SbloccoClassica> createState() => _SbloccoClassicaState();
}

class _SbloccoClassicaState extends State<SbloccoClassica>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const durata = SbloccoClassica.durata;
  late final _tempo = AnimationController(vsync: this, duration: durata)
    ..addStatusListener(_stato);
  late final _cielo = CieloSblocco(widget.parole, GraficaVfx.qualita.value);
  // L'implosione ha spazio per le fratture. Dal ritorno della luce,
  // il disco e il titolo riprendono il ritmo della sequenza originale.
  late final _cosmo = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: .277), weight: 4.12),
    TweenSequenceItem(tween: Tween(begin: .277, end: .352), weight: .50),
    TweenSequenceItem(tween: Tween(begin: .352, end: .39), weight: .86),
    TweenSequenceItem(tween: Tween(begin: .39, end: 1), weight: 5.12),
  ]).animate(_tempo);
  late final _trama =
      CurvedAnimation(parent: _cosmo, curve: const Interval(.65, .86));
  late final _sonoro = SonoroSblocco(_tempo, 'nascita_orbe.mp3');
  bool _avviata = false, _attiva = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final stato = WidgetsBinding.instance.lifecycleState;
    _attiva = stato == null || stato == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _allinea();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _attiva = state == AppLifecycleState.resumed;
    _allinea();
  }

  // Come per la Classificata, conserva il punto di ascolto quando
  // un'altra schermata copre la scena o il telefono va in pausa.
  void _allinea() {
    if (_tempo.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      _salta();
      return;
    }
    final visibile = _attiva &&
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) != false;
    if (visibile && !_tempo.isAnimating) {
      _tempo.forward();
      if (!_avviata) {
        _avviata = true;
        unawaited(_sonoro.avvia());
      } else {
        _sonoro.primoPiano(true);
      }
    } else if (!visibile && _tempo.isAnimating) {
      _tempo.stop();
      _sonoro.primoPiano(false);
    }
  }

  void _stato(AnimationStatus stato) {
    if (stato == AnimationStatus.completed) {
      _sonoro.termina();
      setState(() {});
    }
  }

  void _salta() {
    if (!_tempo.isCompleted) _tempo.value = 1;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sonoro.termina();
    _trama.dispose();
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finita = _tempo.isCompleted;
    final scena = Scaffold(
      backgroundColor: kInchiostro,
      body: LayoutBuilder(builder: (context, box) {
        final bordo = MediaQuery.paddingOf(context);
        final h = box.maxHeight - bordo.vertical;
        final r = math.min((box.maxWidth - bordo.horizontal) * .28, h * .215);
        final centro = Offset(
            bordo.left + (box.maxWidth - bordo.horizontal) / 2,
            bordo.top + h * .43);
        return Stack(fit: StackFit.expand, children: [
          AnimatedBuilder(
            animation: _tempo,
            child: Stack(fit: StackFit.expand, children: [
              ExcludeSemantics(
                  child: Image.asset(kImgNebulosa, fit: BoxFit.cover)),
              const DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                    Color(0xB207081A),
                    Color(0x79100D27),
                    Color(0xED060916)
                  ]))),
              Positioned.fromRect(
                  rect: Rect.fromCircle(center: centro, radius: r),
                  child: FadeTransition(
                      opacity: _trama,
                      child: ClipOval(
                          child: Image.asset(
                              Aspetto.orbe == kImgSfondo
                                  ? kImgArte('osservatorio')
                                  : Aspetto.orbe,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true)))),
              RepaintBoundary(
                  child: CustomPaint(
                      painter: NascitaOrbe(_cosmo, _cielo, centro, r))),
            ]),
            builder: (_, child) {
              final sec = _tempo.value * durata.inMilliseconds / 1000;
              double fase(double inizio, double fine) => Curves.easeInOut
                  .transform(((sec - inizio) / (fine - inizio)).clamp(0, 1));
              final spinta = fase(.32, 4.12) * (1 - fase(4.12, 5.04));
              final urto = fase(3.35, 4.12) * (1 - fase(4.12, 4.64));
              final tremore = 4.6 * urto;
              final buio = .42 * fase(4.62, 4.95) * (1 - fase(5.05, 5.53));
              return Stack(fit: StackFit.expand, children: [
                Transform.translate(
                    offset: Offset(tremore * math.sin(sec * 61),
                        tremore * .68 * math.sin(sec * 83)),
                    child: Transform.scale(
                        scale: 1 + .38 * spinta,
                        alignment: const Alignment(0, -.14),
                        child: child)),
                if (buio > 0) ...[
                  ColoredBox(color: Colors.black.withValues(alpha: buio)),
                  Positioned.fromRect(
                    rect: Rect.fromCircle(center: centro, radius: 3.8),
                    child: Opacity(opacity: buio, child: const DecoratedBox(
                      key: ValueKey('luce-al-centro'),
                      decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(
                        colors: [Color(0xB6F1DFBE), Color(0x639FA7B2), Color(0x207B8CA1), Color(0x007B8CA1)],
                        stops: [0, .18, .42, 1],
                      )),
                    )),
                  ),
                ],
              ]);
            },
          ),
          if (!finita)
            Positioned(
                top: bordo.top + 8,
                right: bordo.right + 12,
                left: bordo.left + 12,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _salta,
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xE00C1025),
                      foregroundColor: kOroChiaro,
                      side: const BorderSide(color: kBordoOro),
                      minimumSize: const Size(44, 44),
                    ),
                    icon: const Icon(Icons.skip_next_rounded, size: 19),
                    label: Text(tr('Salta animazione'), textAlign: TextAlign.center),
                  ),
                )),
          if (finita)
            Positioned(
                left: bordo.left + 14,
                right: bordo.right + 14,
                top: centro.dy + r * 1.18,
                bottom: bordo.bottom + 4,
                child: SingleChildScrollView(
                    child: Column(children: [
                  Semantics(
                      header: true,
                      liveRegion: true,
                      label: tr('Classica 1v1 sbloccata'),
                      child: ExcludeSemantics(
                          child: Text(tr('Duelli online sbloccati'),
                              textAlign: TextAlign.center,
                              style: serif(25, spacing: 0)))),
                  const SizedBox(height: 14),
                  ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: PulsanteOro(tr('Cerca un avversario'),
                          onTap: widget.onCerca)),
                  Wrap(alignment: WrapAlignment.center, children: [
                    TextButton(
                        onPressed: widget.onRiepilogo,
                        child: Text(tr('Riepilogo partita'))),
                    TextButton(
                        onPressed: widget.onHome,
                        child: Text(tr('Torna alla Home'))),
                  ]),
                ]))),
        ]);
      }),
    );
    return scena;
  }
}
