import 'package:flutter/material.dart';
import '../tema.dart';
import 'vfx_cosmici.dart' show ApparizioneCosmica;
import '../servizi/lingua.dart';

/// Illustrazione e contenuto hanno spazi distinti, per mantenere leggibili i comandi.
class ScenaDestinazione extends StatelessWidget {
  final String arte;
  final Widget child;
  final Color accento;
  final Widget? simbolo;
  final double altezzaArte;
  /// Al posto dell'immagine ferma (es. sfondo del profilo animato), se c'è.
  final Widget? arteViva;
  const ScenaDestinazione({
    super.key,
    required this.arte,
    required this.child,
    this.accento = kOro,
    this.simbolo,
    this.altezzaArte = 132,
    this.arteViva,
  });

  @override
  Widget build(BuildContext context) => ApparizioneCosmica(child: Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: accento.withValues(alpha: .46)),
      gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF13192E), Color(0xFF13192E), Color(0xFF0E1125)], stops: [0, .52, 1]),
      boxShadow: [BoxShadow(color: accento.withValues(alpha: .08),
        blurRadius: 28, offset: const Offset(0, 8))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(height: altezzaArte, child: Stack(fit: StackFit.expand, children: [
        arteViva ?? Image.asset(arte, excludeFromSemantics: true, fit: BoxFit.cover, alignment: const Alignment(0, -.2)),
        const DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0x0013192E), Color(0x2013192E), Color(0xFF13192E)],
            stops: [0, .45, 1]))),
        if (simbolo != null) Align(alignment: Alignment.bottomCenter,
          child: Container(padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(shape: BoxShape.circle,
              gradient: RadialGradient(center: Alignment.topLeft, radius: 1.25, colors: [
                Color.lerp(const Color(0xFF13192E), accento, .26)!, const Color(0xFF10132B)]),
              border: Border.all(color: accento.withValues(alpha: .8)),
              boxShadow: [BoxShadow(color: accento.withValues(alpha: .25), blurRadius: 25)]),
            child: simbolo)),
      ])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 16), child: child),
    ]),
  ));
}

/// Una destinazione giocabile, con illustrazione e azione esplicita.
class CartaDestinazione extends StatelessWidget {
  final String titolo, descrizione, arte, azione;
  final IconData icona;
  final Color accento;
  final VoidCallback? onTap;
  final bool principale, completata;
  final Widget? sigillo;
  const CartaDestinazione({
    super.key, required this.titolo, required this.descrizione, required this.arte,
    required this.icona, required this.onTap, this.azione = 'Apri',
    this.accento = kOro, this.principale = false, this.sigillo, this.completata = false,
  });

  @override
  Widget build(BuildContext context) {
    final tinta = onTap == null && !completata ? kSmorto : Color.lerp(accento, Colors.white, .22)!;
    final contenuto = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (!principale) ...[
          sigillo ?? Icon(icona, color: tinta, size: 23),
          const SizedBox(width: 10),
        ],
        Expanded(child: Text(titolo, style: serif(principale ? 23 : 19, spacing: .01))),
      ]),
      const SizedBox(height: 6),
      Text(descrizione, style: const TextStyle(color: Color(0xFFCFD2E8), height: 1.4, fontSize: 14)),
      const SizedBox(height: 10),
      if (principale)
        PulsanteOro(tr(azione), onTap: onTap, dimensione: 15)
      else
        Row(children: [
          Flexible(child: Text(tr(azione), style: TextStyle(color: tinta, fontSize: 14, fontWeight: FontWeight.w700))),
          if (onTap != null || (sigillo == null && !completata && icona != Icons.lock_outline_rounded)) ...[
            const SizedBox(width: 8),
            Icon(onTap == null ? Icons.lock_outline_rounded : Icons.arrow_forward_rounded, color: tinta, size: 18),
          ],
        ]),
    ]);
    if (principale) {
      return ScenaDestinazione(arte: arte, accento: accento, altezzaArte: 112,
        simbolo: sigillo ?? Icon(icona, color: accento, size: 30),
        child: contenuto);
    }
    // Celestial (20/12/2026): riquadro a tutta immagine, titolo serif grande e freccia dorata.
    return Semantics(button: true, enabled: onTap != null, label: '$titolo. $descrizione. ${tr(azione)}', child: Material(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0x59E1C287))),
      color: const Color(0xFF111832),
      child: Stack(children: [
        Positioned.fill(child: Image.asset(arte, excludeFromSemantics: true, fit: BoxFit.cover,
          alignment: const Alignment(.5, -.2), cacheWidth: 900)),
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          colors: [Color(0xFC0D122A), Color(0xEB111832), Color(0x420B1024)], stops: [.01, .41, .9])))),
        Material(type: MaterialType.transparency, child: InkWell(
          onTap: onTap,
          splashColor: tinta.withValues(alpha: .15),
          child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 116), child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
            child: Row(children: [
              Expanded(child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: .78, child: ExcludeSemantics(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(titolo, style: serif(25, color: const Color(0xFFFFF3DB), spacing: -.01)),
                const SizedBox(height: 4),
                Text(descrizione, style: const TextStyle(color: Color(0xFFC5CCE6), height: 1.35, fontSize: 13.5,
                  shadows: [Shadow(color: Color(0xBB000000), blurRadius: 4, offset: Offset(0, 1))])),
                const SizedBox(height: 6),
                Text(tr(azione), style: TextStyle(color: tinta, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: .3)),
              ])))),
              sigillo != null ? SizedBox.square(dimension: 24, child: sigillo) : Icon(completata ? Icons.check_circle_rounded : onTap == null ? Icons.lock_outline_rounded : Icons.chevron_right_rounded,
                color: completata ? const Color(0xFF8EE6B0) : const Color(0xFFFFDFA0), size: 22),
            ])),
          )),
        ),
      ]),
    ));
  }
}
