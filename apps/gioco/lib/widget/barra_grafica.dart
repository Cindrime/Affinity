import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;

/// Una voce della barra in basso: icona normale e attiva (assets/grafica/icone/I1–I8) e nome (per VoiceOver e tocco lungo).
class VoceBarra {
  final String icona, iconaAttiva, titolo;
  final VoidCallback onTap;
  final bool attiva;
  final int conteggio;
  const VoceBarra({required this.icona, required this.iconaAttiva, required this.titolo, required this.onTap, this.attiva = false, this.conteggio = 0});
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
  static const _altezza = 74.0;

  static double altezza(BuildContext context, {required bool cinque}) =>
      _altezza + MediaQuery.paddingOf(context).bottom;

  /// Lo spazio visivo segue il disegno della targa. L'area di tocco
  /// rimane più ampia e il nome completo è disponibile anche con VoiceOver.
  Widget _voce(VoceBarra v, double larghezza, double altezza) => Semantics(
    button: true, selected: v.attiva, label: v.titolo, onTap: v.onTap,
    value: v.conteggio > 0 ? v.conteggio.toString() : null, excludeSemantics: true,
    child: Tooltip(
      message: v.titolo,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: v.onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: const Color(0x38FFE6AC),
          hoverColor: const Color(0x1DFFE6AC),
          focusColor: const Color(0x40FFE6AC),
          borderRadius: BorderRadius.circular(14),
          child: Stack(alignment: Alignment.center, children: [
            if (v.attiva) const Positioned(top: 0, child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFFFDB93),
                borderRadius: BorderRadius.all(Radius.circular(3)),
              ),
              child: SizedBox(width: 28, height: 2),
            )),
            SizedBox(
              width: larghezza,
              height: altezza,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: Image.asset(v.attiva ? v.iconaAttiva : v.icona,
                  width: 28, height: 28, fit: BoxFit.contain, filterQuality: FilterQuality.medium)),
                SizedBox(
                  height: 16,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(v.titolo,
                    maxLines: 1, softWrap: false,
                    style: TextStyle(
                      color: v.attiva ? const Color(0xFFFFE4A1) : const Color(0xFFE0DDF1),
                      fontSize: 12, fontWeight: FontWeight.w700, height: 1,
                      shadows: const [Shadow(color: Colors.black, blurRadius: 2, offset: Offset(0, 1))],
                    ),
                  )),
                ),
              ]),
            ),
            if (v.conteggio > 0)
              Positioned(top: 0, right: 0, child: Badge.count(count: v.conteggio, maxCount: 99,
                backgroundColor: const Color(0xFFA01435), textColor: Colors.white)),
          ]),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cinque = centro != null;
    final numero = voci.length + (cinque ? 1 : 0);
    if (numero == 0) return const SizedBox.shrink();
    final meta = voci.length ~/ 2;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 4, 12, 6 + MediaQuery.paddingOf(context).bottom),
      child: Center(
        heightFactor: 1,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 540),
          height: _altezza - 10,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0x76E6BD83)),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF20203F), Color(0xFF0D0E24)],
            ),
          ),
          child: Stack(fit: StackFit.expand, children: [
            // Il dipinto della targa rimane sostituibile dal pannello.
            // Se ne vede soltanto la trama centrale dietro alle icone.
            RepaintBoundary(child: ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: Transform.scale(
                scale: 1.3,
                child: Image.asset(cinque ? percorsoCinque : percorsoQuattro,
                  fit: BoxFit.cover, alignment: const Alignment(0, .35),
                  opacity: const AlwaysStoppedAnimation(.14)),
              ),
            )),
            FocusTraversalGroup(
              policy: OrderedTraversalPolicy(),
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var i = 0; i < numero; i++)
                  Expanded(child: FocusTraversalOrder(
                    order: NumericFocusOrder(i.toDouble()),
                    child: Semantics(
                      sortKey: OrdinalSortKey(i.toDouble()),
                      child: cinque && i == meta
                          ? Center(child: SizedBox.square(dimension: 54, child: centro))
                          : _voce(voci[cinque && i > meta ? i - 1 : i], double.infinity, 48),
                    ),
                  )),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
