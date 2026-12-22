import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'movimento.dart';
import '../servizi/grafica_nuova.dart';
import '../servizi/lingua.dart';
import '../servizi/consigli.dart';
import '../tema.dart';
import 'marchio.dart';

/// Schermata di avvio di Allusive (dicembre 2026).
///
/// Il primo fotogramma è identico all'avvio di iOS/Android (stesso sfondo con l'anello, stessa «A» al
/// centro, 256 punti come la genera flutter_native_splash): così il passaggio dall'avvio del sistema
/// al gioco non si vede. Poi la «A» si accende, compare la scritta Allusive e il «100%».
/// Prima (build 685) l'avvio del sistema spariva dopo un attimo e al suo posto arrivava un'altra
/// schermata: sembrava che l'app si chiudesse.
class AvvioAllusive extends StatefulWidget {
  /// Falso: subito l'ultimo fotogramma (con «Riduci movimento» succede da solo).
  final bool animata;
  const AvvioAllusive({super.key, this.animata = true});

  static const sfondo = 'assets/grafica/marchio/avvio_sfondo.jpg';
  static const simbolo = 'assets/grafica/marchio/a_allusive.png';

  /// Lato della «A» in punti: l'immagine da 1024 px vale @4x nell'avvio nativo.
  static const lato = 256.0;

  @override
  State<AvvioAllusive> createState() => _AvvioAllusiveState();
}

class _AvvioAllusiveState extends State<AvvioAllusive> with SingleTickerProviderStateMixin {
  late final _consiglio = consiglioAvvio(Lingua.codice.value);
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    final ridotto = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (widget.animata && !ridotto) {
      _c.forward();
    } else {
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _fase(double t, double da, double a) => Curves.easeOut.transform(((t - da) / (a - da)).clamp(0, 1).toDouble());

  @override
  Widget build(BuildContext context) {
    final conSfondo = GraficaNuova.c(AvvioAllusive.sfondo);
    final conSimbolo = GraficaNuova.c(AvvioAllusive.simbolo);
    final ridotto = movimentoRidotto(context);
    return ColoredBox(
      color: const Color(0xFF0D1020),
      child: Stack(fit: StackFit.expand, children: [
        if (conSfondo) Image.asset(AvvioAllusive.sfondo, fit: BoxFit.fill, gaplessPlayback: true, excludeFromSemantics: true) else const Cosmo(child: SizedBox.expand()),
        AnimatedBuilder(
          animation: _c,
          child: RepaintBoundary(
            child: conSimbolo
                ? Image.asset(AvvioAllusive.simbolo, gaplessPlayback: true, semanticLabel: tr('Allusive'))
                : const Center(child: MarchioAffinity(altezza: 150)),
          ),
          builder: (context, marchio) {
            final t = ridotto ? 1.0 : _c.value;
            final luce = _fase(t, .05, .45) * (1 - _fase(t, .55, 1) * .6);
            final scritta = _fase(t, .35, .7);
            final cento = _fase(t, .62, 1);
            return Stack(fit: StackFit.expand, children: [
              Center(
                child: SizedBox.square(
                  dimension: AvvioAllusive.lato,
                  child: CustomPaint(
                    painter: _Alba(t, luce),
                    child: marchio,
                  ),
                ),
              ),
              // La zona sotto la A segue il bordo del simbolo, anche nei display bassi.
              LayoutBuilder(builder: (context, box) {
                final margine = MediaQuery.paddingOf(context).bottom + 8;
                final compatto = box.maxHeight < 730;
                final spazio = (box.maxHeight / 2 - margine - 122).clamp(0.0, 130.0).toDouble();
                if (spazio < 16) return const SizedBox.shrink();
                return Padding(
                  padding: EdgeInsets.only(top: box.maxHeight / 2 + 122, bottom: margine),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      height: spazio,
                      child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Opacity(
                          opacity: scritta,
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - scritta)),
                            child: ExcludeSemantics(child: MarchioAffinity(altezza: compatto ? 28 : 38, scritta: true)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Opacity(
                          opacity: scritta,
                          child: SizedBox(width: 156, height: 3, child: DecoratedBox(
                            decoration: const BoxDecoration(color: Color(0x38FFDFAC)),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: cento,
                              child: const DecoratedBox(decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [kOro, kOroChiaro, kCiano]),
                                boxShadow: [BoxShadow(color: Color(0x8AFFD495), blurRadius: 8)],
                              )),
                            ),
                          )),
                        ),
                        const SizedBox(height: 10),
                        Opacity(
                          opacity: cento,
                          child: ExcludeSemantics(child: Text(tr('{cento}% Allusive', {'cento': (100 * cento).round()}),
                            style: const TextStyle(color: kOroChiaro, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 1.4,
                              fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
                        ),
                      ])),
                    ),
                  ),
                );
              }),
            ]);
          },
        ),
        // Spazio separato per non spostare logo e percentuale alla risposta.
        FutureBuilder<String?>(
          future: _consiglio,
          builder: (context, risposta) {
            final testo = risposta.data;
            if (testo == null || testo.trim().isEmpty) return const SizedBox.shrink();
            return LayoutBuilder(builder: (context, spazio) {
              final margine = MediaQuery.paddingOf(context).bottom + 8;
              final inizio = spazio.maxHeight / 2 + 264;
              final altezza = spazio.maxHeight - inizio - margine;
              if (altezza < 50) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.fromLTRB(24, inizio, 24, margine),
                child: FadeTransition(
                  opacity: ridotto ? const AlwaysStoppedAnimation(1.0) : _c.drive(CurveTween(curve: const Interval(.62, 1))),
                  child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 450),
                    child: Text(testo, textAlign: TextAlign.center, maxLines: altezza >= 72 ? 3 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: kTesto, height: 1.36,
                      shadows: [Shadow(color: kInchiostro, blurRadius: 5)])))),
                ),
              );
            });
          },
        ),
      ]),
    );
  }
}

/// Due punti di luce percorrono l'anello e si spengono all'apparire del nome.
/// Nessun filtro sfocato a pieno schermo, nessun tempo di attesa aggiuntivo.
class _Alba extends CustomPainter {
  final double t, luce;
  const _Alba(this.t, this.luce);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * .46;
    if (r <= 0 || luce <= 0) return;
    final p = Paint()..shader = RadialGradient(
      colors: [kOro.withValues(alpha: .31 * luce), kOro.withValues(alpha: 0)],
    ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, p);
    final u = ((t - .05) / .70).clamp(0.0, 1.0);
    if (u <= 0 || u >= 1) return;
    final intensita = math.sin(math.pi * u);
    final angolo = Curves.easeInOutCubic.transform(u) * math.pi;
    p.shader = null;
    for (final lato in [-1, 1]) {
      for (var i = 0; i < 15; i++) {
        final peso = 1 - i / 15;
        final posizione = c + Offset.fromDirection(
            math.pi / 2 + lato * angolo * (1 - i * .012), r * .93);
        p.color = kOroChiaro.withValues(alpha: intensita * peso * .84);
        canvas.drawCircle(posizione, i == 0 ? 2.2 : peso * 1.3, p);
      }
    }
  }

  @override
  bool shouldRepaint(_Alba old) => old.t != t || old.luce != luce;
}
