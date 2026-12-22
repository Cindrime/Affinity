import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../tema.dart';
import 'movimento.dart';

/// La base occupa il bordo inferiore dell'immagine, senza aggiungere spazio
/// alla scheda. Solo l'anteprima aperta fa scorrere un riflesso sul metallo.
class Piedistallo extends StatelessWidget {
  final Color tinta;
  final Widget child;
  final bool anteprima;

  const Piedistallo({
    super.key,
    required this.tinta,
    required this.child,
    this.anteprima = false,
  });

  @override
  Widget build(BuildContext context) {
    final ridotto = movimentoRidotto(context);
    final oggetto = Transform.scale(
      scale: .86,
      alignment: Alignment.topCenter,
      child: TickerMode(enabled: !ridotto, child: child),
    );
    if (!anteprima || ridotto) {
      return CustomPaint(painter: _Smalto(tinta, 1), child: oggetto);
    }
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 840),
        curve: Curves.easeInOut,
        builder: (_, fase, immagine) => CustomPaint(
          painter: _Smalto(tinta, fase),
          child: immagine,
        ),
        child: oggetto,
      ),
    );
  }
}

class _Smalto extends CustomPainter {
  final Color tinta;
  final double fase;

  const _Smalto(this.tinta, this.fase);

  @override
  void paint(Canvas canvas, Size size) {
    final lato = size.shortestSide;
    if (lato < 20) return;
    final x = size.width / 2;
    final luce = math.sin(math.pi * fase);
    final centro = Offset(x, size.height * .88);
    final alone = Rect.fromCircle(
      center: Offset(x, size.height * .50),
      radius: lato * .49,
    );
    final pennello = Paint()
      ..shader = RadialGradient(
        colors: [
          tinta.withValues(alpha: .44 + luce * .24),
          tinta.withValues(alpha: 0),
        ],
      ).createShader(alone);
    canvas.drawOval(alone, pennello);

    final piano =
        Rect.fromCenter(center: centro, width: lato * .82, height: lato * .14);
    final piede = piano.shift(Offset(0, lato * .042));
    pennello.shader = LinearGradient(
      colors: [
        const Color(0xFF493351),
        tinta,
        const Color(0xFF141832),
        kOro,
        const Color(0xFF44334E),
      ],
      stops: const [0, .13, .47, .83, 1],
    ).createShader(piede);
    canvas.drawOval(piede, pennello);
    pennello.shader = RadialGradient(
      radius: .55,
      colors: [tinta, const Color(0xFF231838)],
    ).createShader(piano);
    canvas.drawOval(piano, pennello);
    pennello
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85
      ..color = Color.lerp(tinta, kOroChiaro, .47)!;
    canvas.drawOval(piano, pennello);
    pennello.style = PaintingStyle.fill;
    final gemma = piano.bottomCenter;
    final r = lato * .036;
    canvas.drawPath(
      Path()
        ..moveTo(gemma.dx, gemma.dy - r)
        ..lineTo(gemma.dx + r * .68, gemma.dy)
        ..lineTo(gemma.dx, gemma.dy + r)
        ..lineTo(gemma.dx - r * .68, gemma.dy)
        ..close(),
      pennello,
    );
    if (fase > 0 && fase < 1) {
      final angolo = math.pi * (1 - fase);
      final punto = centro +
          Offset(
            math.cos(angolo) * piano.width / 2,
            math.sin(angolo) * piano.height / 2,
          );
      pennello.color = kOroChiaro;
      canvas.drawCircle(punto, r * luce, pennello);
    }
  }

  @override
  bool shouldRepaint(_Smalto old) => tinta != old.tinta || fase != old.fase;
}
