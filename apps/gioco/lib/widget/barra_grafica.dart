import 'package:flutter/material.dart';
import '../tema.dart';

/// Una voce della barra in basso: icona normale e attiva (assets/grafica/icone/I1–I8) e scritta.
class VoceBarra {
  final String icona, iconaAttiva, titolo;
  final VoidCallback onTap;
  final bool attiva;
  const VoceBarra({required this.icona, required this.iconaAttiva, required this.titolo, required this.onTap, this.attiva = false});
}

/// Barra in basso con la grafica nuova (targa K12 a 4 voci, K13 con il cammeo al centro a 5 voci).
/// Le immagini passano da Image.asset, quindi «Modifica aspetto» può sostituirle senza build.
class BarraInferiore extends StatelessWidget {
  final List<VoceBarra> voci;

  /// Cammeo centrale (Surrexi accesa): se c'è, la targa è la K13 e le voci si dividono due a sinistra e due a destra.
  final Widget? centro;
  const BarraInferiore({super.key, required this.voci, this.centro});

  static const percorsoQuattro = 'assets/grafica/interfaccia/K12.png';
  static const percorsoCinque = 'assets/grafica/interfaccia/K13.png';
  // misure delle immagini ritagliate (larghezza / altezza)
  static const _rapportoQuattro = 892 / 186, _rapportoCinque = 1013 / 258;

  Widget _voce(VoceBarra v) => Expanded(
    child: Semantics(
      button: true, selected: v.attiva, label: v.titolo, excludeSemantics: true,
      child: InkWell(
        onTap: v.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Image.asset(v.attiva ? v.iconaAttiva : v.icona, width: 34, height: 34, fit: BoxFit.contain),
          const SizedBox(height: 1),
          FittedBox(fit: BoxFit.scaleDown, child: Text(v.titolo, maxLines: 1, style: TextStyle(
            fontSize: Scala.minima, fontWeight: FontWeight.w700, height: 1.1,
            color: v.attiva ? kOroChiaro : const Color(0xFFB7A9E8)))),
        ]),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cinque = centro != null;
    final rapporto = cinque ? _rapportoCinque : _rapportoQuattro;
    final sotto = MediaQuery.of(context).padding.bottom;
    return DecoratedBox(
      // sfumatura scura sotto la targa, così i contenuti della pagina non si leggono attraverso la barra
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0x000E0A24), Color(0xF20E0A24)], stops: [0, .55])),
      child: Padding(
        padding: EdgeInsets.only(bottom: sotto * .6),
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth;
          final h = w / rapporto;
          final fianco = w * (cinque ? .075 : .085);
          final meta = voci.length ~/ 2;
          return SizedBox(
            width: w, height: h,
            child: Stack(children: [
              Positioned.fill(child: Image.asset(cinque ? percorsoCinque : percorsoQuattro, fit: BoxFit.fill)),
              Positioned.fill(child: Padding(
                padding: EdgeInsets.fromLTRB(fianco, h * (cinque ? .30 : .20), fianco, h * (cinque ? .10 : .12)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  for (final v in voci.take(cinque ? meta : voci.length)) _voce(v),
                  if (cinque) Expanded(child: Center(child: centro)),
                  if (cinque) for (final v in voci.skip(meta)) _voce(v),
                ]),
              )),
            ]),
          );
        }),
      ),
    );
  }
}
