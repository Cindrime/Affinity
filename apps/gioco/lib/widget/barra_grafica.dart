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

  /// Altezza totale occupata dalla barra: serve alla pagina per lasciarle lo spazio sotto il contenuto.
  static double altezza(BuildContext context, {required bool cinque}) {
    final mq = MediaQuery.of(context);
    return mq.size.width / (cinque ? _rapportoCinque : _rapportoQuattro) + mq.padding.bottom * .6;
  }

  Widget _voce(VoceBarra v) => Expanded(
    child: Semantics(
      button: true, selected: v.attiva, label: v.titolo, excludeSemantics: true,
      child: InkWell(
        onTap: v.onTap,
        borderRadius: BorderRadius.circular(14),
        // sugli schermi piccoli (iPhone SE, 320 punti) la targa è bassa: l'icona si stringe un poco
        // per lasciare posto alla scritta, invece di uscire dalla barra. Sui telefoni normali resta 34.
        child: LayoutBuilder(builder: (context, c) {
          final icona = c.maxHeight.isFinite ? (c.maxHeight - 18).clamp(20.0, 34.0) : 34.0;
          return Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset(v.attiva ? v.iconaAttiva : v.icona, width: icona, height: icona, fit: BoxFit.contain),
            const SizedBox(height: 1),
            // La scritta deve adattarsi anche all'altezza rimasta sotto l'icona.
            Flexible(
              child: DecoratedBox(
                decoration: BoxDecoration(color: const Color(0xCC0E0A24), borderRadius: BorderRadius.circular(8)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(v.titolo, maxLines: 1, style: TextStyle(
                    fontSize: Scala.minima + 1, fontWeight: FontWeight.w800, height: 1.15,
                    shadows: const [Shadow(color: Color(0xFF000000), blurRadius: 3)],
                    color: v.attiva ? kOroChiaro : const Color(0xFFF1ECFF)))),
                ),
              ),
            ),
          ]);
        }),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cinque = centro != null;
    final rapporto = cinque ? _rapportoCinque : _rapportoQuattro;
    final sotto = MediaQuery.of(context).padding.bottom;
    // niente fondo scuro: sotto la targa si vede lo sfondo della pagina (la pagina lascia lo spazio con altezza())
    return Padding(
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
    );
  }
}
