import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../tema.dart';
import 'movimento.dart';

/// Stesso formato dell'illustrazione. Il riflesso si ferma dopo un solo passaggio.
class LustroPremio extends StatelessWidget {
  final Color colore;
  final Widget child;
  final bool attivo;
  const LustroPremio({
    super.key,
    required this.colore,
    required this.child,
    this.attivo = true,
  });

  static Color metallo(int posto) => switch (posto) {
        2 => const Color(0xFFCEE0FD),
        3 => const Color(0xFFF2A87E),
        _ => kOro,
      };

  @override
  Widget build(BuildContext context) {
    if (!attivo) return child;
    Widget dipingi(double fase, Widget? immagine) => CustomPaint(
          painter: _Lustro(colore, fase),
          child: immagine,
        );
    if (movimentoRidotto(context)) return dipingi(1, child);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        duration: const Duration(milliseconds: 960),
        tween: Tween(begin: 0, end: 1),
        curve: Curves.easeOutCubic,
        builder: (_, fase, immagine) => dipingi(fase, immagine),
        child: child,
      ),
    );
  }
}

class _Lustro extends CustomPainter {
  final Color colore;
  final double fase;
  const _Lustro(this.colore, this.fase);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    if (r < 8) return;
    final c = size.center(Offset.zero);
    final curva = math.sin(math.pi * fase);
    final luce = Paint()
      ..shader = RadialGradient(
        colors: [
          colore.withValues(alpha: .1),
          colore.withValues(alpha: .26 + .18 * curva),
          colore.withValues(alpha: 0),
        ],
        stops: const [0, .64, 1],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, luce);
    final orbita = Rect.fromCircle(center: c, radius: r * .87);
    final tratto = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85
      ..color = colore.withValues(alpha: .6);
    for (final inizio in [-.95, math.pi - .95]) {
      final a = inizio + (fase - 1) * 1.8;
      canvas.drawArc(orbita, a - 1.38, 1.25, false, tratto);
      final punto = c + Offset.fromDirection(a, r * .87);
      final d = math.min(r * .12, 6.0);
      canvas.drawPath(
        Path()
          ..moveTo(punto.dx, punto.dy - d)
          ..lineTo(punto.dx + .56 * d, punto.dy)
          ..lineTo(punto.dx, punto.dy + d)
          ..lineTo(punto.dx - .56 * d, punto.dy)
          ..close(),
        Paint()..color = Color.lerp(colore, kOroChiaro, curva)!,
      );
    }
  }

  @override
  bool shouldRepaint(_Lustro old) => colore != old.colore || fase != old.fase;
}

/// Riempimento finito, senza alterare la posizione annunciata dal lettore.
class TraguardoPremio extends StatelessWidget {
  final double valore;
  const TraguardoPremio(this.valore, {super.key});

  @override
  Widget build(BuildContext context) {
    if (movimentoRidotto(context)) return TracciaCeleste(valore);
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 640),
      tween: Tween(begin: 0, end: valore),
      curve: Curves.easeOutCubic,
      builder: (_, progresso, __) => TracciaCeleste(progresso),
    );
  }
}
