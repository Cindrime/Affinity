import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// Rosa dell'osservatorio. Tutta la decorazione è statica e resta fuori
/// dall'albero semantico. Il simbolo al centro può essere sostituito.
class RosaCeleste extends StatelessWidget {
  final double lato;
  final Color accento;
  final Widget? simbolo;
  final bool ali;

  const RosaCeleste({
    super.key,
    required this.lato,
    this.accento = const Color(0xFFFFD896),
    this.simbolo,
    this.ali = false,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: lato,
          width: ali ? double.infinity : lato,
          child: CustomPaint(
            painter: _Rosa(accento, ali, simbolo == null),
            child: simbolo == null ? null : Center(child: simbolo),
          ),
        ),
      );
}

class _Rosa extends CustomPainter {
  final Color colore;
  final bool ali, stella;
  const _Rosa(this.colore, this.ali, this.stella);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide * .42;
    if (r <= 0) return;
    final c = size.center(Offset.zero);
    final penna = Paint();
    if (ali) {
      final ala = math.min(size.width * .42, r * 6);
      penna
        ..shader = LinearGradient(colors: [
          colore.withAlpha(0),
          colore,
          colore,
          colore.withAlpha(0),
        ]).createShader(Rect.fromCenter(center: c, width: 2 * ala, height: 2))
        ..strokeWidth = .8;
      for (final segno in [-1, 1]) {
        canvas.drawLine(c.translate(segno * r * 1.65, 0),
            c.translate(segno * ala, 0), penna);
        canvas.drawCircle(c.translate(segno * r * 1.42, 0), 1.2, penna);
      }
    }
    penna.shader = null;
    canvas.drawCircle(c, r, penna..color = const Color(0xEB10152C));
    penna
      ..color = colore.withAlpha(180)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9;
    canvas.drawCircle(c, r, penna);
    final cielo = Rect.fromCircle(center: c, radius: r * 1.13);
    for (final arco in [0.0, math.pi]) {
      canvas.drawArc(cielo, arco + .18, 1.16, false, penna);
      canvas.drawCircle(
          c + Offset.fromDirection(arco + 1.56, r * 1.13), .85, penna);
    }
    if (!stella) return;
    final rosa = Path();
    for (var i = 0; i < 16; i++) {
      final misura = i.isOdd
          ? .19
          : i % 4 == 0
              ? .8
              : .46;
      final punto = c + Offset.fromDirection(math.pi * i / 8, r * misura);
      if (i == 0) {
        rosa.moveTo(punto.dx, punto.dy);
      } else {
        rosa.lineTo(punto.dx, punto.dy);
      }
    }
    canvas.drawPath(
        rosa..close(),
        penna
          ..style = PaintingStyle.fill
          ..color = colore);
    canvas.drawCircle(c, r * .11, penna..color = const Color(0xFF20203F));
  }

  @override
  bool shouldRepaint(_Rosa old) =>
      colore != old.colore || ali != old.ali || stella != old.stella;
}
