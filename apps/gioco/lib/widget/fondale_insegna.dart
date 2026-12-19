import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../tema.dart';

/// Decoro dipinto dietro all'insegna, all'interno della banda già riservata
/// all'illustrazione. Il ritratto e lo stemma restano in primo piano.
class FondaleInsegna extends StatelessWidget {
  final String arte;
  final Widget? animazione;
  final Color tinta;
  final bool stendardi;

  const FondaleInsegna({
    super.key,
    required this.arte,
    required this.tinta,
    this.animazione,
    this.stendardi = false,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Stack(fit: StackFit.expand, children: [
          animazione ??
              Image.asset(arte,
                  fit: BoxFit.cover, alignment: const Alignment(0, -.2)),
          RepaintBoundary(
              child: CustomPaint(painter: _Insegna(tinta, stendardi))),
        ]),
      );
}

class _Insegna extends CustomPainter {
  final Color tinta;
  final bool stendardi;

  const _Insegna(this.tinta, this.stendardi);

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final y = size.height / 2;
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x9812112C), Color(0x1812112C), Color(0x9812112C)],
          ).createShader(Offset.zero & size));
    canvas.save();
    canvas.translate(x, 0);
    final r = math.min(x * .88, 160.0);
    final oro = Paint()
      ..style = PaintingStyle.stroke
      ..color = kOro.withValues(alpha: .82)
      ..strokeWidth = .85;
    for (final verso in [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(verso, 1);
      if (stendardi) {
        // Il bordo risvolta verso il castello. Le pieghe riprendono il colore del club.
        canvas.translate(math.min(r * .67, 94.0), 0);
        const w = 15.0;
        final h = size.height * .76;
        final drappo = Path()
          ..moveTo(-w, 0)
          ..lineTo(w, 0)
          ..lineTo(w, h - 9)
          ..lineTo(0, h)
          ..lineTo(-w, h - 9)
          ..close();
        canvas.drawPath(
            drappo,
            Paint()
              ..shader = LinearGradient(
                colors: [
                  kInchiostro,
                  Color.lerp(kInchiostro, tinta, .62)!,
                  Color.lerp(kInchiostro, tinta, .25)!,
                  kInchiostro
                ],
                stops: const [0, .28, .76, 1],
              ).createShader(drappo.getBounds()));
        canvas.drawPath(drappo, oro);
        canvas.drawLine(const Offset(-w, 6), const Offset(w, 6), oro);
        canvas.drawLine(const Offset(-w + 3, 0), Offset(-w + 3, h - 11), oro);
        canvas.drawLine(const Offset(w - 3, 0), Offset(w - 3, h - 11), oro);
        _stella(canvas, Offset(0, y * .62), 6);
      } else {
        // Gli archi incisi convergono dietro al ritratto.
        canvas.drawPath(
            Path()
              ..moveTo(0, 8)
              ..quadraticBezierTo(r * .66, 3, r, y * .98)
              ..quadraticBezierTo(r * .72, y * 1.42, 0, y * 1.38),
            oro);
        canvas.drawPath(
            Path()
              ..moveTo(0, y * .57)
              ..quadraticBezierTo(r * .78, y * .48, r, y * .98),
            Paint()
              ..color = Color.lerp(tinta, Colors.white, .26)!
              ..style = PaintingStyle.stroke
              ..strokeWidth = .75);
        _stella(canvas, Offset(r, y * .98), 6);
        canvas.drawCircle(
            Offset(r * .72, y * .47), 1.6, Paint()..color = kOroChiaro);
      }
      canvas.restore();
    }
    canvas.restore();
  }

  void _stella(Canvas canvas, Offset centro, double r) {
    canvas.save();
    canvas.translate(centro.dx, centro.dy);
    canvas.drawCircle(
        Offset.zero,
        r * 1.9,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xA6FFE499), Color(0x00FFE499)],
          ).createShader(
              Rect.fromCircle(center: Offset.zero, radius: r * 1.9)));
    canvas.drawPath(
        Path()
          ..moveTo(0, -r * 1.5)
          ..lineTo(r * .24, -r * .26)
          ..lineTo(r, 0)
          ..lineTo(r * .24, r * .26)
          ..lineTo(0, r * 1.5)
          ..lineTo(-r * .24, r * .26)
          ..lineTo(-r, 0)
          ..lineTo(-r * .24, -r * .26)
          ..close(),
        Paint()..color = kOroChiaro);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Insegna oldDelegate) =>
      tinta != oldDelegate.tinta || stendardi != oldDelegate.stendardi;
}
