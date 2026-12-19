import 'package:flutter/material.dart';
import '../tema.dart';
import 'movimento.dart';

/// Linguetta a smalto. Il piccolo castone resta visibile anche quando
/// il colore della selezione non è distinguibile.
class SceltaSalone extends StatelessWidget {
  final String testo;
  final bool attiva;
  final IconData? icona;
  final VoidCallback onTap;
  final Color tinta;

  const SceltaSalone({
    super.key,
    required this.testo,
    required this.attiva,
    required this.onTap,
    this.icona,
    this.tinta = kOro,
  });

  @override
  Widget build(BuildContext context) {
    final contrasto = MediaQuery.highContrastOf(context);
    final movimento = !movimentoRidotto(context);
    final chiaro = Color.lerp(tinta, Colors.white, .58)!;
    return ChoiceChip(
      selected: attiva,
      onSelected: (_) {
        // Riporta in vista la linguetta tagliata senza spostare la pagina
        // verticale (il profilo ha entrambi gli assi di scorrimento).
        final scorrimento = Scrollable.maybeOf(context, axis: Axis.horizontal);
        final oggetto = context.findRenderObject();
        if (scorrimento != null && oggetto is RenderBox) {
          final posizione = scorrimento.position;
          final vista = scorrimento.context.findRenderObject();
          if (vista is RenderBox && posizione.hasContentDimensions) {
            final sinistra =
                oggetto.localToGlobal(Offset.zero, ancestor: vista).dx;
            if (sinistra < 0 ||
                sinistra + oggetto.size.width > vista.size.width) {
              posizione.ensureVisible(oggetto,
                  alignment: .5,
                  duration: movimento
                      ? const Duration(milliseconds: 170)
                      : Duration.zero,
                  curve: Curves.easeOutCubic);
            }
          }
        }
        onTap();
      },
      materialTapTargetSize: MaterialTapTargetSize.padded,
      shape: BordoInciso(attivo: attiva),
      showCheckmark: false,
      pressElevation: 0,
      elevation: 0,
      selectedColor: contrasto ? Colors.white : chiaro,
      backgroundColor: const Color(0xF610112C),
      side: BorderSide(
          color: attiva
              ? tinta
              : (contrasto ? kTesto : Color.lerp(kBordoTasto, tinta, .25)!)),
      avatar: icona == null
          ? null
          : Icon(icona, size: 17, color: attiva ? kInchiostro : chiaro),
      label: Text(testo,
          style: TextStyle(
            fontFamily: 'AffinitySans',
            fontFamilyFallback: const ['Apple Color Emoji', 'Noto Color Emoji'],
            fontWeight: FontWeight.w700,
            color: attiva ? kInchiostro : kTesto,
          )),
    );
  }
}

/// Sottili riflessi e incastonatura, senza immagini o animazioni di fondo.
class BordoInciso extends RoundedRectangleBorder {
  final bool attivo;
  const BordoInciso({
    required this.attivo,
    super.side,
    super.borderRadius = const BorderRadius.all(Radius.circular(11)),
  });

  @override
  BordoInciso copyWith(
          {BorderSide? side, BorderRadiusGeometry? borderRadius}) =>
      BordoInciso(
          attivo: attivo,
          side: side ?? this.side,
          borderRadius: borderRadius ?? this.borderRadius);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    super.paint(canvas, rect, textDirection: textDirection);
    if (rect.height < 18 || rect.width < 28) return;
    final vetro = borderRadius.resolve(textDirection).toRRect(rect.deflate(1));
    canvas.drawRRect(
        vetro,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: attivo
                ? const [
                    Color(0xA6FFFFFF),
                    Color(0x00FFFFFF),
                    Color(0x0067331D),
                    Color(0x3467331D)
                  ]
                : const [Color(0x235D78BE), Color(0x005D78BE)],
          ).createShader(rect));
    if (attivo) {
      final centro = rect.bottomCenter - const Offset(0, 3.5);
      final smalto = Paint()..color = const Color(0xFF774D29);
      canvas.drawPath(
          Path()
            ..moveTo(centro.dx - 3.5, centro.dy)
            ..relativeLineTo(3.5, -2.5)
            ..relativeLineTo(3.5, 2.5)
            ..relativeLineTo(-3.5, 2.5)
            ..close(),
          smalto);
    }
  }

  @override
  bool operator ==(Object other) =>
      other is BordoInciso && super == other && other.attivo == attivo;
  @override
  int get hashCode => Object.hash(super.hashCode, attivo);
}

/// Un solo piano di inchiostro per fondo e feedback tattile.
class TargaSalone extends StatelessWidget {
  final Widget child;
  final Color tinta;
  final bool attiva;
  const TargaSalone(
      {super.key, required this.child, this.tinta = kOro, this.attiva = true});

  @override
  Widget build(BuildContext context) {
    final bordo = MediaQuery.highContrastOf(context)
        ? kTesto
        : attiva
            ? tinta.withValues(alpha: .5)
            : kBordoTasto;
    return Material(
      color: kInchiostro,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: bordo)),
      clipBehavior: Clip.antiAlias,
      child: Ink(
          decoration: BoxDecoration(
              gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(tinta.withValues(alpha: attiva ? .16 : .06),
                  const Color(0xFF171633)),
              const Color(0xFF13162E),
              const Color(0xFF1F193A)
            ],
          )),
          child: child),
    );
  }
}
