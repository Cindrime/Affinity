import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import '../tema.dart';
import 'regia_esito.dart';

/// Due comete incorniciano il titolo. Nella vittoria si raccolgono verso
/// la parola, nella rivelazione si separano lasciando una falce di luna.
class FregioEsito extends StatelessWidget {
  final bool vittoria;
  final Widget child;
  const FregioEsito({super.key, required this.vittoria, required this.child});

  @override
  Widget build(BuildContext context) {
    Widget lato(bool destro) => Expanded(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: FaseEsito(
                inizio: .02,
                fine: vittoria ? .4 : .58,
                builder: (_, fase, __) => CustomPaint(
                  size: const Size(double.infinity, 18),
                  painter: _Cometa(fase, vittoria, destro),
                ),
              ),
            ),
          ),
        );
    return LayoutBuilder(builder: (_, box) {
      // Con il testo grande la priorità è sempre la leggibilità del titolo.
      if (box.maxWidth < 200 ||
          MediaQuery.textScalerOf(context).scale(17) > 24) {
        return child;
      }
      return Row(children: [
        lato(false),
        ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth - 36),
            child: child),
        lato(true),
      ]);
    });
  }
}

class _Cometa extends CustomPainter {
  final double fase;
  final bool vittoria, destro;
  const _Cometa(this.fase, this.vittoria, this.destro);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 23) return;
    canvas.save();
    if (destro) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final colore = vittoria ? kOro : const Color(0xFF91DFFF);
    final tinta = vittoria ? kOroChiaro : const Color(0xFFD8F5FF);
    final y = size.height / 2;
    final t = Curves.easeInOutCubic.transform(fase);
    final corsa = vittoria ? t : 1 - t;
    final tratto = size.width - 22;
    final impulso = math.sin(math.pi * fase);
    final penna = Paint()..strokeWidth = 1;
    final x = 11 + tratto * corsa;
    if (tratto > 6) {
      final linea = Rect.fromLTWH(10, y - 1, tratto + 2, 2);
      penna.shader = LinearGradient(
        colors: [
          colore.withValues(alpha: .18),
          colore.withValues(alpha: .75),
          colore.withValues(alpha: .18),
        ],
        stops: [0, .1 + .8 * corsa, 1],
      ).createShader(linea);
      canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), penna);
      penna.shader = null;
      canvas.drawCircle(
          Offset(11 + tratto * (1 - corsa), y), 1.4, penna..color = tinta);
    }
    canvas.translate(x, y);
    final radio = 7 + impulso * 2;
    final halo = Rect.fromCircle(center: Offset.zero, radius: radio);
    penna.shader = RadialGradient(colors: [
      colore.withValues(alpha: .46 + .25 * impulso),
      colore.withValues(alpha: 0),
    ]).createShader(halo);
    canvas.drawOval(halo, penna);
    penna.shader = null;
    penna.color = tinta;
    if (vittoria) {
      final r = 5 + impulso * 2;
      canvas.drawPath(
          Path()
            ..moveTo(0, -r)
            ..quadraticBezierTo(.65, -.75, r * .8, 0)
            ..quadraticBezierTo(.65, .75, 0, r)
            ..quadraticBezierTo(-.65, .75, -r * .8, 0)
            ..quadraticBezierTo(-.65, -.75, 0, -r)
            ..close(),
          penna);
    } else {
      canvas.drawPath(
          Path()
            ..moveTo(2, -4.5)
            ..cubicTo(-6, -4, -6, 4, 2, 4.5)
            ..cubicTo(-2, 2.5, -2, -2.5, 2, -4.5)
            ..close(),
          penna);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Cometa old) =>
      fase != old.fase || vittoria != old.vittoria || destro != old.destro;
}
