import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/qualita_vfx.dart';
import '../tema.dart';
import 'movimento.dart';

/// Luci di scena solo nello spazio dell'illustrazione. Una breve apertura
/// dell'arco, poi i riflettori restano fermi anche se la schermata rimane aperta.
class PalcoParty extends StatelessWidget {
  final Color colore;
  final Widget child;
  final bool podio;
  const PalcoParty(
      {super.key,
      required this.colore,
      required this.child,
      this.podio = false});

  @override
  Widget build(BuildContext context) => Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
              child: IgnorePointer(
                  child: RepaintBoundary(
            child: ValueListenableBuilder<QualitaVfx>(
              valueListenable: GraficaVfx.qualita,
              builder: (context, _, __) {
                if (MediaQuery.highContrastOf(context))
                  return const SizedBox.shrink();
                Widget luce(double t) =>
                    CustomPaint(painter: _Ribalta(colore, t, podio));
                if (movimentoRidotto(context)) return luce(1);
                return TweenAnimationBuilder<double>(
                  duration: Duration(milliseconds: podio ? 1060 : 680),
                  tween: Tween(begin: 0, end: 1),
                  builder: (_, t, __) => luce(t),
                );
              },
            ),
          ))),
          child,
        ],
      );
}

class _Ribalta extends CustomPainter {
  final Color colore;
  final double t;
  final bool podio;
  const _Ribalta(this.colore, this.t, this.podio);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width, h = size.height;
    final apertura = Curves.easeOutCubic.transform(t);
    final centro = Offset(w / 2, h * .53);
    final pennello = Paint();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // Coni di luce e due rosoni di scintille, senza sfocature né saveLayer.
    for (final lato in [-1, 1]) {
      final accento = lato < 0 ? colore : const Color(0xFFFF98CD);
      final x = centro.dx + lato * w * (.12 + .22 * apertura);
      final luce = Path()
        ..moveTo(x - 6, 0)
        ..lineTo(x + 6, 0)
        ..lineTo(centro.dx + w * .26, h)
        ..lineTo(centro.dx - w * .26, h)
        ..close();
      pennello.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accento.withAlpha(0),
          accento.withAlpha(55),
          accento.withAlpha(0)
        ],
        stops: const [0, .13, 1],
      ).createShader(Offset.zero & size);
      canvas.drawPath(luce, pennello);
      pennello.shader = null;
      final r = math.min(h * .42, w * .145);
      final fulcro = Offset(x, h * (lato < 0 ? .43 : .57));
      final accensione = ((t - (lato < 0 ? .08 : .22)) / .74).clamp(0.0, 1.0);
      if (accensione == 0) continue;
      final espansione = Curves.easeOut.transform(accensione);
      for (var i = 0; i < (podio ? 16 : 12); i++) {
        final direzione =
            Offset.fromDirection((i + .23) * math.pi / (podio ? 8 : 6));
        final punto =
            fulcro + direzione * r * (i.isEven ? 1 : .68) * espansione;
        pennello
          ..strokeWidth = 1.15
          ..strokeCap = StrokeCap.round
          ..color = (i % 3 == 0 ? kOroChiaro : accento)
              .withAlpha((190 * espansione).round());
        canvas.drawLine(
            punto - direzione * r * .27 * espansione, punto, pennello);
        if (i.isEven) canvas.drawCircle(punto + direzione * 4, 1.55, pennello);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Ribalta old) =>
      old.t != t || old.colore != colore || old.podio != podio;
}
