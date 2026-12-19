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
  // misure delle immagini ritagliate (larghezza / altezza)
  static const _rapportoQuattro = 892 / 186, _rapportoCinque = 1013 / 258;

  /// Altezza totale occupata dalla barra: serve alla pagina per lasciarle lo spazio sotto il contenuto.
  static double altezza(BuildContext context, {required bool cinque}) {
    final mq = MediaQuery.of(context);
    return mq.size.width / (cinque ? _rapportoCinque : _rapportoQuattro) + mq.padding.bottom;
  }

  // Riquadri interni delle due targhe, misurati sui pixel delle immagini (pixel della targa / misura della targa).
  // Ogni voce sta al centro del suo scomparto tra le stelline divisorie: così icona e cornice restano allineate
  // su qualunque larghezza di schermo, perché tutto scala con la targa.
  static const _altoQuattro = 64 / 186, _bassoQuattro = 152 / 186;
  static const _scompartiQuattro = [58 / 892, 261 / 892, 446 / 892, 629 / 892, 836 / 892];
  static const _altoCinque = 116 / 258, _bassoCinque = 212 / 258;
  static const _scompartiCinque = [[60 / 1013, 257 / 1013], [257 / 1013, 395 / 1013], [622 / 1013, 754 / 1013], [754 / 1013, 952 / 1013]];
  // cerchio del cammeo nella K13
  static const _cammeo = Rect.fromLTRB(440 / 1013, 66 / 258, 575 / 1013, 198 / 258);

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
            if (v.attiva) const Positioned.fill(child: DecoratedBox(
              decoration: BoxDecoration(gradient: RadialGradient(
                radius: .72,
                colors: [Color(0x31EEA948), Color(0x00F2A854)],
              )),
            )),
            SizedBox(
              width: larghezza,
              height: altezza,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: Image.asset(v.attiva ? v.iconaAttiva : v.icona,
                  width: 36, height: 36, fit: BoxFit.contain, filterQuality: FilterQuality.medium)),
                SizedBox(
                  height: altezza < 34 ? 11 : 13,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(v.titolo,
                    maxLines: 1, softWrap: false,
                    style: TextStyle(
                      color: v.attiva ? const Color(0xFFFFE4A1) : const Color(0xFFFFFAFE),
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
    final rapporto = cinque ? _rapportoCinque : _rapportoQuattro;
    final sotto = MediaQuery.of(context).padding.bottom;
    // niente fondo scuro: sotto la targa si vede lo sfondo della pagina (la pagina lascia lo spazio con altezza())
    return Padding(
        padding: EdgeInsets.only(bottom: sotto),
        child: LayoutBuilder(builder: (context, c) {
          if (voci.isEmpty) return const SizedBox.shrink();
          final w = c.maxWidth;
          final h = w / rapporto;
          final alto = h * (cinque ? _altoCinque : _altoQuattro);
          final basso = h * (cinque ? _bassoCinque : _bassoQuattro);
          // scomparti [sinistra, destra] in frazioni della larghezza
          final List<List<double>> scomparti;
          if (cinque && voci.length == 4) {
            scomparti = _scompartiCinque;
          } else if (!cinque && voci.length == 4) {
            scomparti = [for (var i = 0; i < 4; i++) [_scompartiQuattro[i], _scompartiQuattro[i + 1]]];
          } else {
            // numero di voci diverso: divide in parti uguali lo spazio interno della targa
            final a = _scompartiQuattro.first, b = _scompartiQuattro.last, n = voci.isEmpty ? 1 : voci.length;
            scomparti = [for (var i = 0; i < voci.length; i++) [a + (b - a) * i / n, a + (b - a) * (i + 1) / n]];
          }
          // Estendi il tocco attorno all’icona senza spostare la grafica.
          // I confini a metà fra i centri evitano che due voci si sovrappongano.
          final centri = [for (final s in scomparti) (s.first + s.last) * w / 2];
          double latoTocco(int i) {
            final distanze = [
              if (i > 0) centri[i] - centri[i - 1],
              if (i + 1 < centri.length) centri[i + 1] - centri[i],
              if (cinque) (centri[i] - _cammeo.center.dx * w).abs(),
              2 * centri[i], 2 * (w - centri[i]),
            ];
            return distanze.reduce((a, b) => a < b ? a : b);
          }
          final altezzaTocco = (basso - alto).clamp(44.0, double.infinity);
          final centroW = (_cammeo.width * w).clamp(44.0, double.infinity);
          final centroH = (_cammeo.height * h).clamp(44.0, double.infinity);
          Widget ordinata(double x, Widget child) => FocusTraversalOrder(
            order: NumericFocusOrder(x),
            child: Semantics(sortKey: OrdinalSortKey(x), child: child),
          );
          return SizedBox(
            width: w, height: h,
            child: FocusTraversalGroup(
              policy: OrderedTraversalPolicy(),
              child: Stack(children: [
                Positioned.fill(child: RepaintBoundary(
                  child: Image.asset(cinque ? percorsoCinque : percorsoQuattro, fit: BoxFit.fill,
                    color: const Color(0x280A0C20), colorBlendMode: BlendMode.srcATop),
                )),
                for (var i = 0; i < voci.length; i++)
                  Positioned(
                    left: centri[i] - latoTocco(i) / 2, width: latoTocco(i),
                    top: (alto + basso - altezzaTocco) / 2, height: altezzaTocco,
                    child: ordinata(centri[i], _voce(voci[i],
                        (scomparti[i].last - scomparti[i].first) * w * .90, basso - alto)),
                  ),
                if (cinque)
                  Positioned(
                    left: _cammeo.center.dx * w - centroW / 2, top: _cammeo.center.dy * h - centroH / 2,
                    width: centroW, height: centroH,
                    child: ordinata(_cammeo.center.dx * w, Center(child: centro)),
                  ),
              ]),
            ),
          );
        }),
    );
  }
}
