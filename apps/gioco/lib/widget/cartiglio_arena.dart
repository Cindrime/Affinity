import 'package:flutter/material.dart';
import '../tema.dart';

/// Una cornice ferma, con lo stesso ingombro della scheda di origine.
/// I rombi seguono esclusivamente il turno comunicato dalla stanza.
class CartiglioArena extends StatelessWidget {
  final Widget child;
  final Color sinistra, destra;
  final String? arte;
  final int turno, totale;
  final EdgeInsets padding;
  const CartiglioArena({
    super.key,
    required this.child,
    this.arte,
    this.sinistra = kOroChiaro,
    this.destra = kCiano,
    this.turno = -1,
    this.totale = 0,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    final contrasto = MediaQuery.highContrastOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: kInchiostro,
        image: arte == null || contrasto
            ? null
            : DecorationImage(
                image: AssetImage(kImgArte(arte!)),
                fit: BoxFit.cover,
                alignment: const Alignment(0, -.2),
                opacity: .4),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(colors: [
            sinistra.withAlpha(contrasto ? 14 : 39),
            const Color(0x95100F25),
            destra.withAlpha(contrasto ? 14 : 39),
          ]),
        ),
        child: CustomPaint(
          foregroundPainter:
              _IncisioneArena(sinistra, destra, turno, totale, contrasto),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _IncisioneArena extends CustomPainter {
  final Color a, b;
  final int turno, totale;
  final bool contrasto;
  const _IncisioneArena(
      this.a, this.b, this.turno, this.totale, this.contrasto);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(.65);
    final bordo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(colors: [
        a.withAlpha(contrasto ? 255 : 160),
        kOroChiaro.withAlpha(contrasto ? 255 : 85),
        b.withAlpha(contrasto ? 255 : 160),
      ]).createShader(rect);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(19)), bordo);
    if (size.width < 144 || size.height < 50) return;
    final penna = Paint()..strokeWidth = .85;
    for (final destra in [false, true]) {
      canvas.save();
      if (destra) {
        canvas.translate(size.width, 0);
        canvas.scale(-1, 1);
      }
      penna.color = (destra ? b : a).withAlpha(215);
      penna.style = PaintingStyle.stroke;
      canvas.drawPath(
          Path()
            ..moveTo(6, 33)
            ..quadraticBezierTo(7, 7, 33, 6)
            ..lineTo(56, 6),
          penna);
      penna.style = PaintingStyle.fill;
      canvas.drawPath(
          Path()
            ..moveTo(58, 6)
            ..lineTo(62, 4)
            ..lineTo(66, 6)
            ..lineTo(62, 8)
            ..close(),
          penna);
      canvas.restore();
    }
    if (turno < 0 || totale < 1 || totale > 10 || size.width < totale * 16 + 40)
      return;
    for (var i = 0; i < totale; i++) {
      final x = size.width / 2 + (i - (totale - 1) / 2) * 16;
      final y = size.height - 6;
      final r = i == turno ? 3.8 : 2.4;
      penna.color = i == turno
          ? kOroChiaro
          : i < turno
              ? a
              : kSmorto;
      penna.style = i <= turno ? PaintingStyle.fill : PaintingStyle.stroke;
      canvas.drawPath(
          Path()
            ..moveTo(x - r, y)
            ..lineTo(x, y - r)
            ..lineTo(x + r, y)
            ..lineTo(x, y + r)
            ..close(),
          penna);
    }
  }

  @override
  bool shouldRepaint(_IncisioneArena old) =>
      old.a != a ||
      old.b != b ||
      old.turno != turno ||
      old.totale != totale ||
      old.contrasto != contrasto;
}

/// Il messaggio resta annunciabile anche nella barra compatta in partita.
class AvvisoArena extends StatelessWidget {
  final String messaggio;
  final bool compatto;
  final bool rete;
  const AvvisoArena(this.messaggio,
      {super.key, this.compatto = false, this.rete = true});

  @override
  Widget build(BuildContext context) {
    final testo = Text(messaggio,
        textAlign: TextAlign.center,
        style: TextStyle(
            color: kArancio,
            fontSize: compatto ? 13 : 14,
            fontWeight: FontWeight.w600));
    return Semantics(
        liveRegion: true,
        child: compatto
            ? testo
            : Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                decoration: BoxDecoration(
                    color: const Color(0xF4221928),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kArancio.withAlpha(125))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                      rete
                          ? Icons.cloud_off_rounded
                          : Icons.info_outline_rounded,
                      size: 18,
                      color: kArancio),
                  const SizedBox(width: 8),
                  Flexible(child: testo),
                ]),
              ));
  }
}
