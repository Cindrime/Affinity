part of '../tema.dart';

/// Simboli disegnati nella stessa griglia, senza dipendenze dai glifi del telefono.
enum SegnoCeleste { avanti, conferma, chiudi, blocco, attesa }

class SegnoComando extends StatelessWidget {
  final SegnoCeleste segno;
  final Color colore;
  final double lato;
  const SegnoComando(this.segno,
      {super.key, this.colore = kOroChiaro, this.lato = 24});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
            size: Size.square(lato),
            painter: _IncisoreComando(
                segno,
                colore,
                segno == SegnoCeleste.avanti &&
                    Directionality.of(context) == TextDirection.rtl)),
      );
}

class _IncisoreComando extends CustomPainter {
  final SegnoCeleste segno;
  final Color colore;
  final bool inverti;
  const _IncisoreComando(this.segno, this.colore, this.inverti);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    final u = size.shortestSide / 24;
    canvas.scale(inverti ? -u : u, u);
    final p = Paint()
      ..color = colore
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.65;
    void stella(double x, double y, double r) {
      canvas.drawPath(
          Path()
            ..moveTo(x, y - r)
            ..lineTo(x + r * .36, y - r * .32)
            ..lineTo(x + r, y)
            ..lineTo(x + r * .36, y + r * .32)
            ..lineTo(x, y + r)
            ..lineTo(x - r * .36, y + r * .32)
            ..lineTo(x - r, y)
            ..lineTo(x - r * .36, y - r * .32)
            ..close(),
          Paint()..color = colore);
    }

    switch (segno) {
      case SegnoCeleste.avanti:
        canvas.drawPath(
            Path()
              ..moveTo(-2, -6)
              ..lineTo(4, 0)
              ..lineTo(-2, 6),
            p);
        stella(-5, 0, 2.7);
      case SegnoCeleste.blocco:
        canvas.drawPath(
            Path()
              ..moveTo(-5, -2)
              ..lineTo(-5, -5)
              ..cubicTo(-5, -12, 5, -12, 5, -5)
              ..lineTo(5, -2),
            p);
        canvas.drawRRect(
            RRect.fromLTRBR(-8, -2, 8, 10, const Radius.circular(3)), p);
        stella(0, 4, 3.8);
      case SegnoCeleste.conferma:
      case SegnoCeleste.chiudi:
        if (segno == SegnoCeleste.conferma) {
          canvas.drawPath(
              Path()
                ..moveTo(-5, 0)
                ..lineTo(-1, 4)
                ..lineTo(6, -4),
              p);
        } else {
          canvas.drawPath(
              Path()
                ..moveTo(-4, -4)
                ..lineTo(4, 4)
                ..moveTo(-4, 4)
                ..lineTo(4, -4),
              p);
        }
        for (final a in [.35, math.pi + .35]) {
          canvas.drawArc(const Rect.fromLTWH(-10, -10, 20, 20), a, math.pi - .7,
              false, p..strokeWidth = 1);
        }
        stella(10, 0, 2);
        stella(-10, 0, 2);
      case SegnoCeleste.attesa:
        canvas.drawArc(const Rect.fromLTWH(-9, -9, 18, 18), .45, 5.4, false, p);
        stella(9, 0, 3);
        stella(0, 0, 5);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IncisoreComando old) =>
      segno != old.segno || colore != old.colore || inverti != old.inverti;
}

class AttesaCeleste extends StatefulWidget {
  final double lato;
  final Color colore;
  const AttesaCeleste({super.key, this.lato = 24, this.colore = kOroChiaro});
  @override
  State<AttesaCeleste> createState() => _AttesaCelesteState();
}

class _AttesaCelesteState extends State<AttesaCeleste>
    with SingleTickerProviderStateMixin {
  late final _giro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1700));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (movimentoRidotto(context)) {
      _giro.reset();
    } else if (!_giro.isAnimating) {
      _giro.repeat();
    }
  }

  @override
  void dispose() {
    _giro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
      label: tr('Caricamento…'),
      child: RotationTransition(
          turns: _giro,
          child: SegnoComando(SegnoCeleste.attesa,
              lato: widget.lato, colore: widget.colore)));
}

/// La ghiera segue il cursore nativo e mantiene la sua geometria di interazione.
class _CursoreAstrale extends RoundSliderThumbShape {
  const _CursoreAstrale();
  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final colore = Color.lerp(kSmorto, kOroChiaro, enableAnimation.value)!;
    canvas.drawCircle(center, 9, Paint()..color = kInchiostro);
    canvas.drawCircle(
        center,
        8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = colore);
    final r = 4 + activationAnimation.value;
    canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy - r)
          ..lineTo(center.dx + r * .76, center.dy)
          ..lineTo(center.dx, center.dy + r)
          ..lineTo(center.dx - r * .76, center.dy)
          ..close(),
        Paint()..color = colore);
  }
}

/// Il valore è già annunciato dal contatore del torneo.
class TracciaCeleste extends StatelessWidget {
  final double valore;
  const TracciaCeleste(this.valore, {super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
          child: CustomPaint(
        size: const Size(double.infinity, 8),
        painter:
            _Traccia(valore.clamp(0, 1).toDouble(), Directionality.of(context)),
      ));
}

class _Traccia extends CustomPainter {
  final double frazione;
  final TextDirection direzione;
  const _Traccia(this.frazione, this.direzione);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 10) return;
    canvas.save();
    if (direzione == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final y = size.height / 2;
    final x = 4 + (size.width - 8) * frazione;
    final p = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF545879);
    canvas.drawLine(Offset(4, y), Offset(size.width - 4, y), p);
    if (frazione > 0) {
      p.shader = const LinearGradient(colors: [kViola, kCiano, kOroChiaro])
          .createShader(Rect.fromLTWH(0, 0, x, size.height));
      canvas.drawLine(Offset(4, y), Offset(x, y), p);
      p.shader = null;
      canvas.drawPath(
          Path()
            ..moveTo(x, 0)
            ..lineTo(x + 4, y)
            ..lineTo(x, size.height)
            ..lineTo(x - 4, y)
            ..close(),
          p..color = kOroChiaro);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Traccia old) =>
      old.frazione != frazione || old.direzione != direzione;
}
