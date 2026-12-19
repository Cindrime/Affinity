import 'package:flutter/material.dart';
import '../../tema.dart';

/// Incisioni puramente decorative. Non partecipano al layout, ai tocchi o agli
/// annunci e non richiedono animazioni continue durante la partita.
enum FregioMini { filo, anelli, cristallo, ponte, pergamena, vetro, specchio }

class IncisioneMini extends CustomPainter {
  final FregioMini motivo;
  final int indice;
  final bool ultimo, acceso;
  const IncisioneMini(this.motivo,
      {this.indice = 0, this.ultimo = false, this.acceso = false});

  @override
  bool? hitTest(Offset position) => false;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width, h = size.height;
    final bordo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final tinta = Paint();
    switch (motivo) {
      case FregioMini.filo:
        // Il centro della perla è a 14 + 1 + 15 punti dal bordo. Gli 8 punti
        // finali appartengono allo spazio fra due perle.
        final y = (h - 8) / 2;
        void segmento(double a, double b, bool luce) {
          canvas.drawLine(
              Offset(30, a),
              Offset(30, b),
              bordo
                ..strokeWidth = 4
                ..color =
                    luce ? const Color(0x33FFE0A6) : const Color(0x228798EA));
          canvas.drawLine(
              Offset(30, a),
              Offset(30, b),
              bordo
                ..strokeWidth = 1
                ..color = luce ? kOroChiaro : const Color(0xA98C98CD));
        }
        if (indice > 0) segmento(0, y - 15, acceso);
        if (!ultimo) {
          segmento(y + 15, h, acceso);
          canvas.drawCircle(Offset(30, h - 4), 2,
              tinta..color = acceso ? kOroChiaro : kViola);
        }
      case FregioMini.anelli:
        canvas.save();
        canvas.translate(w / 2, h / 2);
        canvas.rotate(-.64);
        for (final x in [-.15, .15]) {
          final forma = Rect.fromCenter(
              center: Offset(x * w, 0), width: w * .56, height: h * .4);
          canvas.drawOval(
              forma,
              bordo
                ..strokeWidth = 1.6
                ..color = x < 0 ? kOro : kCiano);
        }
        canvas.drawCircle(Offset(0, -h * .19), 1.2, tinta..color = kOroChiaro);
        canvas.restore();
      case FregioMini.cristallo:
        final cima = Offset(w * .52, h * .04),
            sx = Offset(w * .18, h * .37),
            dx = Offset(w * .82, h * .34),
            centro = Offset(w * .56, h * .47),
            base = Offset(w * .46, h * .96);
        void faccia(Color colore, List<Offset> punti) => canvas.drawPath(
            Path()..addPolygon(punti, true), tinta..color = colore);
        faccia(const Color(0xFFDABFFF), [cima, sx, centro]);
        faccia(const Color(0xFF91DEF0), [cima, dx, centro]);
        faccia(const Color(0xFF9A76DF), [sx, centro, base]);
        faccia(const Color(0xFF6950B6), [dx, centro, base]);
        canvas.drawPath(
            Path()..addPolygon([sx, cima, dx, base], true),
            bordo
              ..color = kOroChiaro
              ..strokeWidth = .7);
      case FregioMini.ponte:
        final arco = Path()
          ..moveTo(2, h * .65)
          ..quadraticBezierTo(w / 2, -h * .06, w - 2, h * .65);
        canvas.drawPath(
            arco,
            bordo
              ..color = const Color(0x4955DEFF)
              ..strokeWidth = 4);
        canvas.drawPath(
            arco,
            bordo
              ..color = kCiano
              ..strokeWidth = 1.2);
        for (final x in [2.0, w - 2]) {
          canvas.drawLine(
              Offset(x, h * .46),
              Offset(x, h * .82),
              bordo
                ..color = kOro
                ..strokeWidth = 2);
          canvas.drawCircle(Offset(x, h * .45), 1.7, tinta..color = kOroChiaro);
        }
        canvas.drawCircle(
            Offset(w / 2, h * .30), 1.9, tinta..color = kOroChiaro);
      case FregioMini.pergamena:
        for (final x in [4.0, w - 10]) {
          final rect = Rect.fromLTWH(x, 6, 6, h - 12);
          canvas.drawRRect(
              RRect.fromRectAndRadius(rect, const Radius.circular(3)),
              tinta
                ..shader = const LinearGradient(colors: [
                  Color(0xFF75462C),
                  Color(0xFFF3D5A1),
                  Color(0xFFAB7246),
                  Color(0xFF4F2A36)
                ]).createShader(rect));
          for (final y in [10.0, h - 10]) {
            canvas.drawLine(
                Offset(x, y), Offset(x + 6, y), bordo..color = kOroChiaro);
          }
        }
      case FregioMini.vetro:
        // Fondo opaco anche fra le facce, per non svelare l’immagine.
        final rect = Offset.zero & size;
        canvas.drawRect(
            rect,
            tinta
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const [
                    Color(0xFF655587),
                    Color(0xFF394675),
                    Color(0xFF4B386C),
                    Color(0xFF326073)
                  ][indice % 4],
                  const Color(0xFF16152F)
                ],
              ).createShader(rect));
        tinta.shader = null;
        final eclat = Path()
          ..addPolygon([
            Offset.zero,
            Offset(w, 0),
            Offset(w * .27, h * .42),
            Offset(0, h)
          ], true);
        canvas.drawPath(eclat, tinta..color = const Color(0x20D9F9FF));
        canvas.drawLine(Offset(w * .27, h * .42), Offset(w, h),
            bordo..color = const Color(0x3089D2FF));
        canvas.drawRect(
            rect.deflate(.55),
            bordo
              ..color = const Color(0x886E94BA)
              ..strokeWidth = .8);
      case FregioMini.specchio:
        final rect = Rect.fromLTWH(1, 1, w - 2, h - 2);
        final specchio = RRect.fromRectAndRadius(rect, Radius.circular(h / 2));
        canvas.drawRRect(
            specchio,
            tinta
              ..shader = const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF2E4064),
                    Color(0xFF443C6C),
                    Color(0xFF1F2343),
                    Color(0xFF12243C),
                    Color(0xFF3B4269)
                  ],
                  stops: [
                    0,
                    .24,
                    .25,
                    .72,
                    1
                  ]).createShader(rect));
        canvas.drawRRect(specchio, bordo..color = const Color(0xABBDA0DA));
    }
  }

  @override
  bool shouldRepaint(IncisioneMini old) =>
      motivo != old.motivo ||
      indice != old.indice ||
      ultimo != old.ultimo ||
      acceso != old.acceso;
}
