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
    return LayoutBuilder(builder: (context, limiti) {
      // Il bordo dell'illustrazione resta visibile anche quando si ingrandisce il testo.
      final compatta = limiti.maxWidth < 324 || MediaQuery.textScalerOf(context).scale(14) > 17;
      final larghezza = (limiti.maxWidth * .4).clamp(96.0, 180.0).toDouble();
      return Semantics(button: true, enabled: onTap != null, child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(21),
          side: BorderSide(color: accento.withValues(alpha: .45))),
        color: const Color(0xFF161C32),
        child: Stack(children: [
          Positioned(top: 0, bottom: 0, right: 0, width: larghezza, child: Stack(fit: StackFit.expand, children: [
            Image.asset(arte, excludeFromSemantics: true, fit: BoxFit.cover),
            DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              colors: const [Color(0xFF161C32), Color(0xD9161C32), Color(0x10161C32)],
              stops: [0, compatta ? .76 : .44, 1]))),
          ])),
          Material(type: MaterialType.transparency, child: InkWell(
            onTap: onTap,
            splashColor: tinta.withValues(alpha: .15),
            child: Padding(padding: EdgeInsets.fromLTRB(14, 12, larghezza * (compatta ? .25 : .56), 12),
              child: contenuto),
          )),
        ]),
      ));
    });
  }
}
