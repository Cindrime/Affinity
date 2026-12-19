import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import '../tema.dart';
import 'movimento.dart';

/// La costellazione si disegna una volta sola. L'anteprima usa due rami
/// laterali, così il ritratto o l'orbe restano al centro senza sovrapposizioni.
class FiligranaPremio extends StatelessWidget {
  final Widget child;
  final Color tinta;
  final bool completa;
  const FiligranaPremio({
    super.key,
    required this.child,
    this.tinta = kOro,
    this.completa = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget scena(double fase, Widget? contenuto) => CustomPaint(
          foregroundPainter: _StellePremio(tinta, fase, completa),
          child: contenuto,
        );
    if (movimentoRidotto(context)) return scena(1, child);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 940),
        curve: Curves.easeInOutCubic,
        builder: (_, fase, contenuto) => scena(fase, contenuto),
        child: child,
      ),
    );
  }
}

class _StellePremio extends CustomPainter {
  final Color tinta;
  final double fase;
  final bool completa;
  const _StellePremio(this.tinta, this.fase, this.completa);

  static const _traccia = [
    Offset(.08, .68),
    Offset(.18, .42),
    Offset(.32, .51),
    Offset(.46, .22),
    Offset(.56, .55),
    Offset(.71, .31),
    Offset(.82, .62),
    Offset(.93, .49),
  ];
  static const _ramo = [
    Offset(.05, .61),
    Offset(.115, .49),
    Offset(.08, .31),
    Offset(.16, .18),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || fase == 0) return;
    final punti = completa ? _traccia : _ramo;
    final avanzamento = fase * (punti.length - 1);
    final pennello = Paint();
    final gemma = Color.lerp(tinta, kOroChiaro, .55)!;
    for (var lato = 0; lato < (completa ? 1 : 2); lato++) {
      Offset posizione(int i) => Offset(
            (lato == 0 ? punti[i].dx : 1 - punti[i].dx) * size.width,
            punti[i].dy * size.height,
          );
      for (var i = 0; i < punti.length && i <= avanzamento; i++) {
        final centro = posizione(i);
        final frazione = (avanzamento - i).clamp(0.0, 1.0);
        if (i < punti.length - 1) {
          canvas.drawLine(
              centro,
              Offset.lerp(centro, posizione(i + 1), frazione)!,
              pennello
                ..shader = null
                ..strokeWidth = .85
                ..color = tinta.withValues(alpha: .64));
        }
        final r = (i.isEven ? 3.4 : 5.2) + math.sin(frazione * math.pi) * 2;
        final alone = Rect.fromCircle(center: centro, radius: r * 2.35);
        pennello
          ..color = const Color(0xFFFFFFFF)
          ..shader = RadialGradient(
            colors: [tinta.withValues(alpha: .86), tinta.withValues(alpha: 0)],
          ).createShader(alone);
        canvas.drawOval(alone, pennello);
        final stella = Path();
        for (var k = 0; k < 8; k++) {
          final p = centro +
              Offset.fromDirection(k * math.pi / 4, k.isOdd ? r * .29 : r);
          if (k == 0) {
            stella.moveTo(p.dx, p.dy);
          } else {
            stella.lineTo(p.dx, p.dy);
          }
        }
        canvas.drawPath(
            stella..close(),
            pennello
              ..shader = null
              ..color = gemma);
      }
    }
  }

  @override
  bool shouldRepaint(_StellePremio old) =>
      fase != old.fase || tinta != old.tinta || completa != old.completa;
}
