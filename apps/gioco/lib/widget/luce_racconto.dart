import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'movimento.dart';

/// Una scia di pulviscolo attraversa la copertina una sola volta.
/// L'immagine e la tipografia restano ferme su livelli separati.
class LuceRacconto extends StatelessWidget {
  final Color tinta;
  const LuceRacconto({super.key, required this.tinta});

  @override
  Widget build(BuildContext context) {
    final ferma = movimentoRidotto(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: ferma ? 1 : 0, end: 1),
          duration: ferma ? Duration.zero : const Duration(milliseconds: 2200),
          builder: (_, fase, __) => CustomPaint(
            painter: _Filigrana(tinta, fase),
          ),
        ),
      ),
    );
  }
}

class _Filigrana extends CustomPainter {
  final Color tinta;
  final double fase;
  _Filigrana(this.tinta, this.fase);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final area = Offset.zero & size;
    final luce = Paint();
    final forza = math.sin(math.pi * fase);
    canvas.save();
    canvas.clipRect(area);
    final centro = Offset(size.width * (.12 + .72 * fase), size.height * .18);
    luce.shader = RadialGradient(
      colors: [
        tinta.withValues(alpha: .1 + .16 * forza),
        tinta.withValues(alpha: 0),
      ],
    ).createShader(Rect.fromCircle(center: centro, radius: size.width * .48));
    canvas.drawRect(area, luce);
    luce.shader = null;
    for (var i = 0; i < 30; i++) {
      final x = (i * .618034 + .04) % 1;
      final y = (i * 43 % 67 + 8) * .01;
      final punto = Offset(x * size.width, y * size.height - fase * (4 + i % 9));
      final scintilla = math.exp(-70 * math.pow(x - fase, 2)) * forza;
      luce.color = tinta.withValues(alpha: .24 + (i % 3) * .08 + .52 * scintilla);
      final r = .55 + (i % 4) * .14 + scintilla * .5;
      canvas.drawCircle(punto, r, luce);
      if (i % 6 == 0) {
        final d = r * 3;
        luce.strokeWidth = .9;
        canvas.drawLine(punto - Offset(0, d), punto + Offset(0, d), luce);
        canvas.drawLine(punto - Offset(d, 0), punto + Offset(d, 0), luce);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Filigrana old) => fase != old.fase || tinta != old.tinta;
}
