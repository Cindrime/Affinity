import 'package:flutter/material.dart';
import '../tema.dart';
import 'movimento.dart';

/// Segnalibro dei sei passaggi del tutorial. Senza passo diventa un fregio.
class FiloDiLuce extends StatelessWidget {
  final int? passo;
  const FiloDiLuce({super.key, this.passo});

  @override
  Widget build(BuildContext context) {
    final p = passo;
    final linea = TweenAnimationBuilder<double>(
      duration: p == null || movimentoRidotto(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      tween: Tween(end: p?.toDouble() ?? -1),
      builder: (_, valore, __) => CustomPaint(
        size: const Size(double.infinity, 18),
        painter: _Filo(valore),
      ),
    );
    return p == null
        ? ExcludeSemantics(child: linea)
        : Semantics(value: '${p + 1} / 6', liveRegion: true, child: linea);
  }
}

class _Filo extends CustomPainter {
  final double passo;
  const _Filo(this.passo);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 32) return;
    final centro = size.center(Offset.zero);
    final guida = passo >= 0;
    final dx = (size.width - 24) / 5;
    final t = guida ? Offset(12 + passo * dx, centro.dy) : centro;
    final penna = Paint();
    final colore = guida ? kCiano : kOroChiaro;
    final linea = LinearGradient(
      colors: [
        Colors.transparent,
        kOro,
        guida ? const Color(0xFF766998) : kOro,
        Colors.transparent
      ],
      stops: [
        0,
        guida ? (t.dx - 5) / size.width : .42,
        guida ? (t.dx + 5) / size.width : .58,
        1
      ],
    );
    canvas.drawLine(Offset(0, centro.dy), Offset(size.width, centro.dy),
        penna..shader = linea.createShader(Offset.zero & size));
    penna.shader = null;
    if (guida) {
      for (int i = 0; i < 6; i++) {
        final punto = Offset(12 + i * dx, centro.dy);
        canvas.drawCircle(
            punto, 3.4, penna..color = i <= passo ? kOro : kSmorto);
        if (i > passo)
          canvas.drawCircle(punto, 2.2, penna..color = kInchiostro);
      }
    } else {
      for (final dx in [-17.0, 17.0]) {
        canvas.drawCircle(t.translate(dx, 0), 2.3, penna..color = kOro);
      }
    }
    canvas.drawCircle(
        t,
        11,
        penna
          ..shader = RadialGradient(
            colors: [
              colore.withValues(alpha: .64),
              colore.withValues(alpha: 0)
            ],
          ).createShader(Rect.fromCircle(center: t, radius: 11)));
    penna.shader = null;
    final stella = Path()
      ..moveTo(0, -9)
      ..lineTo(2, -2)
      ..lineTo(8, 0)
      ..lineTo(2, 2)
      ..lineTo(0, 9)
      ..lineTo(-2, 2)
      ..lineTo(-8, 0)
      ..lineTo(-2, -2)
      ..close();
    canvas.drawPath(stella.shift(t), penna..color = colore);
    canvas.drawCircle(t, 1.6, penna..color = Colors.white);
  }

  @override
  bool shouldRepaint(_Filo oldDelegate) => passo != oldDelegate.passo;
}
