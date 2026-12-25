import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'figure_celesti.dart';

/// Tutta la progressione deriva dal profilo, anche dopo un cambio di telefono.
/// Una sola incisione statica separata dal movimento delle comete della Home.
class SferaEvolutiva extends StatelessWidget {
  final int parole;
  final List<String> costellazioni;
  const SferaEvolutiva(this.parole, this.costellazioni, {super.key});
  static int livello(int n) =>
      const [25, 100, 250, 500, 1000].where((x) => n >= x).length;
  @override
  Widget build(BuildContext context) => CustomPaint(
      painter: _Sfera(
          livello(parole),
          parole.clamp(0, 25),
          costellazioni
              .where(figureAstrali.containsKey)
              .toList()
              .reversed
              .take(3)
              .toList()));
}

class _Sfera extends CustomPainter {
  final int stadio, passi;
  final List<String> figure;
  _Sfera(this.stadio, this.passi, this.figure);
  @override
  void paint(Canvas c, Size s) {
    if (s.isEmpty) return;
    final r = s.shortestSide / 2;
    c.translate(s.width / 2, s.height / 2);
    c.scale(r / 100);
    final p = Paint();
    const oro = Color(0xfffadd9d), ghiaccio = Color(0xff94eeff);
    void alone(Offset o, double d, Color col) {
      final area = Rect.fromCircle(center: o, radius: d);
      c.drawOval(
          area,
          p
            ..shader = RadialGradient(colors: [col, col.withValues(alpha: 0)])
                .createShader(area));
      p.shader = null;
    }

    for (int i = 0; i < passi; i++) {
      final a = 2 * math.pi * i / 25;
      final punto = Offset.fromDirection(a - math.pi / 2, 80);
      c.drawCircle(punto, i % 5 == 0 ? 1.15 : .66, p..color = oro);
    }
    if (stadio >= 1) {
      for (int i = 0; i < 54; i++) {
        c.drawCircle(Offset.fromDirection(i * 2.4, 32 + i * 17 % 44),
            .36 + (i % 3) * .17, p..color = Colors.white70);
      }
    }
    if (stadio >= 2) {
      alone(const Offset(-34, -20), 50, const Color(0x9D8742C5));
      alone(const Offset(35, 21), 44, const Color(0x8038B7EF));
    }
    if (stadio >= 3) {
      c.save();
      c.rotate(-.43);
      for (int j = 0; j < (stadio >= 4 ? 3 : 1); j++) {
        final orbita = Rect.fromCenter(
            center: Offset.zero, width: 183 - j * 7, height: 62 + j * 13);
        c.drawOval(
            orbita,
            p
              ..color = (j == 0 ? oro : ghiaccio).withValues(alpha: .68)
              ..strokeWidth = .45
              ..style = PaintingStyle.stroke);
        p.style = PaintingStyle.fill;
        final o = Offset.fromDirection(.3 + j * 2.67, 1)
            .scale(orbita.width / 2, orbita.height / 2);
        alone(o, 10, ghiaccio);
        c.drawCircle(o, 2 + j * .37, p..color = oro);
      }
      c.restore();
    }
    if (stadio >= 5) {
      for (int i = 0; i < 190; i++) {
        final a = i * .037 + (i.isOdd ? math.pi : 0);
        final o = Offset.fromDirection(a, 21 + i * .28 + math.sin(i * 25) * 6);
        c.drawCircle(
            o, i % 5 == 0 ? 1.1 : .63, p..color = i % 3 == 0 ? oro : ghiaccio);
      }
    }
    for (final (i, tema) in figure.indexed) {
      final o =
          Offset.fromDirection(-math.pi / 2 + const [0, 2.46, -2.46][i], 67);
      alone(o, 24, const Color(0xee101027));
      c.save();
      c.translate(o.dx - 18, o.dy - 12.6);
      IncisioneAstrale(TavolaAstrale(tema, [], {}), sigillo: true)
          .paint(c, const Size(36, 25.2));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Sfera old) =>
      stadio != old.stadio ||
      passi != old.passi ||
      figure.join('|') != old.figure.join('|');
}
