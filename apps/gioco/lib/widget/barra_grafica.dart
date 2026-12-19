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
  Widget _voce(VoceBarra v, bool cinque) => Semantics(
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
          child: Padding(
            padding: EdgeInsets.only(top: cinque ? 19 : 21, bottom: 5),
            child: Stack(alignment: Alignment.center, children: [
            if (v.attiva)
              const Positioned.fill(child: DecoratedBox(
                decoration: BoxDecoration(gradient: RadialGradient(
                  radius: .55,
                  colors: [Color(0x66F6AC4B), Color(0x00F6AC4B)],
                )),
              )),
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Image.asset(v.attiva ? v.iconaAttiva : v.icona,
                width: cinque ? 23 : 26, height: cinque ? 23 : 26,
                fit: BoxFit.contain, filterQuality: FilterQuality.medium),
              _titolo(v.titolo, oro: v.attiva),
            ]),
            if (v.conteggio > 0)
              Positioned(top: 0, right: 0, child: Badge.count(count: v.conteggio, maxCount: 99,
                backgroundColor: const Color(0xFFA01435), textColor: Colors.white)),
          ])),
        ),
      ),
    ),
  );

  Widget _titolo(String testo, {required bool oro}) => SizedBox(
    height: 14,
    child: FittedBox(fit: BoxFit.scaleDown, child: Text(testo,
      maxLines: 1, softWrap: false,
      style: TextStyle(
        color: oro ? const Color(0xFFFFE6A6) : const Color(0xFFFAF5FF),
        fontSize: 12, fontWeight: FontWeight.w800, height: 1,
        shadows: const [
          Shadow(color: Color(0xFF09041F), blurRadius: 4),
          Shadow(color: Colors.black, blurRadius: 2, offset: Offset(0, 1)),
        ],
      ),
    )),
  );

  Widget _cammeo() => Stack(alignment: Alignment.center, children: [
    Positioned.fill(top: 3, bottom: 9, child: centro!),
    Positioned(bottom: 11, child: IgnorePointer(child: ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF211635),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFDFB475), width: .8),
        ),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5),
          child: _titolo('Surrexi', oro: true)),
      ),
    ))),
  ]);

  @override
  Widget build(BuildContext context) {
    final cinque = centro != null;
    final numero = voci.length + (cinque ? 1 : 0);
    if (numero == 0) return const SizedBox.shrink();
    final meta = voci.length ~/ 2;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SizedBox(
            height: _altezza,
            child: Stack(clipBehavior: Clip.none, children: [
              // Solo la stella della K13 sporge sopra la barra. I controlli
              // restano nei 74 punti riservati, fuori dall'area di sistema.
              Positioned(left: 0, right: 0, top: cinque ? -16 : 0, bottom: 0,
                child: Image.asset(cinque ? percorsoCinque : percorsoQuattro,
                  fit: BoxFit.fill, filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true)),
              Positioned.fill(child: FractionallySizedBox(
                widthFactor: .90,
                child: FocusTraversalGroup(
                  policy: OrderedTraversalPolicy(),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    // Segui i divisori dorati sui due lati del cammeo.
                    for (var i = 0; i < numero; i++)
                      Expanded(
                        flex: !cinque ? 1 : i == meta ? 22 : (i == 0 || i == numero - 1) ? 21 : 18,
                        child: FocusTraversalOrder(
                          order: NumericFocusOrder(i.toDouble()),
                          child: Semantics(
                            sortKey: OrdinalSortKey(i.toDouble()),
                            child: cinque && i == meta
                                ? _cammeo()
                                : _voce(voci[cinque && i > meta ? i - 1 : i], cinque),
                          ),
                        ),
                      ),
                  ]),
                ),
              )),
            ]),
          ),
        ),
      ),
    );
  }
}
