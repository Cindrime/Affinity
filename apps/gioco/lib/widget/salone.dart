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
      selectedColor: const Color(0x00000000),
      backgroundColor: const Color(0x00000000),
      side: BorderSide.none,
      label: Text(testo,
          style: TextStyle(
            fontFamily: 'AffinitySans',
            fontFamilyFallback: const ['Apple Color Emoji', 'Noto Color Emoji'],
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: attiva ? kOroVivo : contrasto ? Colors.white : kNebbia,
          )),
    );
  }
}

/// Celestial: la voce scelta ha un filo di luce dorata sotto e un velo che sale dal basso.
class BordoInciso extends RoundedRectangleBorder {
  final bool attivo;
  const BordoInciso({
    required this.attivo,
    super.side,
    super.borderRadius = BorderRadius.zero,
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
    canvas.drawLine(rect.bottomLeft, rect.bottomRight, Paint()..color = kFiletto);
    if (!attivo) return;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
        begin: Alignment.bottomCenter, end: Alignment.topCenter,
        colors: [Color(0x40E7B66C), Color(0x00E7B66C)]).createShader(rect));
    canvas.drawRect(Rect.fromLTRB(rect.left, rect.bottom - 2, rect.right, rect.bottom), Paint()..color = kOroVivo);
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
            ? kFiletto
            : const Color(0x33E1C287);
    return Material(
      color: kInchiostro,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
          side: BorderSide(color: bordo)),
      clipBehavior: Clip.antiAlias,
      child: Ink(
          decoration: BoxDecoration(
              gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(tinta.withValues(alpha: attiva ? .10 : .03),
                  const Color(0xFF1A1E38)),
              const Color(0xFF141832),
              const Color(0xFF141832)
            ],
          )),
          child: child),
    );
  }
}
