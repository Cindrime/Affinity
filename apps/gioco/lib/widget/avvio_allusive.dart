import 'package:flutter/material.dart';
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
    return ColoredBox(
      color: const Color(0xFF0D1020),
      child: Stack(fit: StackFit.expand, children: [
        if (conSfondo) Image.asset(AvvioAllusive.sfondo, fit: BoxFit.fill, gaplessPlayback: true) else const Cosmo(child: SizedBox.expand()),
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final luce = _fase(t, .05, .45) * (1 - _fase(t, .55, 1) * .6);
            final scritta = _fase(t, .35, .7);
            final cento = _fase(t, .62, 1);
            return Stack(fit: StackFit.expand, children: [
              Center(
                child: SizedBox.square(
                  dimension: AvvioAllusive.lato,
                  child: DecoratedBox(
                    decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                      BoxShadow(color: kOro.withValues(alpha: .28 * luce), blurRadius: 60, spreadRadius: 6),
                    ]),
                    child: conSimbolo
                        ? Image.asset(AvvioAllusive.simbolo, gaplessPlayback: true, semanticLabel: tr('Allusive'))
                        : const Center(child: MarchioAffinity(altezza: 150)),
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(0, .5),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Opacity(
                    opacity: scritta,
                    child: Transform.translate(offset: Offset(0, 14 * (1 - scritta)), child: const MarchioAffinity(altezza: 34, scritta: true)),
                  ),
                  const SizedBox(height: 10),
                  Opacity(
                    opacity: cento,
                    child: Text(tr('{cento}% Allusive', {'cento': (100 * cento).round()}),
                        style: const TextStyle(color: kCiano, fontSize: 16, letterSpacing: 2)),
                  ),
                ]),
              ),
            ]);
          },
        ),
        // Spazio separato per non spostare logo e percentuale alla risposta.
        FutureBuilder<String?>(
          future: _consiglio,
          builder: (context, risposta) {
            final testo = risposta.data;
            if (testo == null) return const SizedBox.shrink();
            return LayoutBuilder(builder: (context, spazio) {
              final margine = MediaQuery.paddingOf(context).bottom + 8;
              final altezza = spazio.maxHeight * .25 - 38 - margine;
              if (altezza < 50) return const SizedBox.shrink();
              return Padding(
                padding: EdgeInsets.fromLTRB(24, spazio.maxHeight * .75 + 38, 24, margine),
                child: FadeTransition(
                  opacity: _c.drive(CurveTween(curve: const Interval(.62, 1))),
                  child: Text(testo, textAlign: TextAlign.center, maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: kOroChiaro)),
                ),
              );
            });
          },
        ),
      ]),
    );
  }
}
