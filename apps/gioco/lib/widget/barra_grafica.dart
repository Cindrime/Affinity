import 'package:flutter/material.dart';

/// Una voce della barra in basso: icona normale e attiva (assets/grafica/icone/I1–I8) e nome (per VoiceOver e tocco lungo).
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

  // Riquadri interni delle due targhe, misurati sui pixel delle immagini (pixel della targa / misura della targa).
  // Ogni voce sta al centro del suo scomparto tra le stelline divisorie: così icona e cornice restano allineate
  // su qualunque larghezza di schermo, perché tutto scala con la targa.
  static const _altoQuattro = 64 / 186, _bassoQuattro = 152 / 186;
  static const _scompartiQuattro = [58 / 892, 261 / 892, 446 / 892, 629 / 892, 836 / 892];
  static const _altoCinque = 116 / 258, _bassoCinque = 212 / 258;
  static const _scompartiCinque = [[60 / 1013, 257 / 1013], [257 / 1013, 395 / 1013], [622 / 1013, 754 / 1013], [754 / 1013, 952 / 1013]];
  // cerchio del cammeo nella K13
  static const _cammeo = Rect.fromLTRB(440 / 1013, 66 / 258, 575 / 1013, 198 / 258);

  /// Solo l'icona, centrata nello scomparto: le scritte non ci stavano dentro la cornice (si leggono con VoiceOver).
  /// La voce attiva usa l'icona dorata.
  Widget _voce(VoceBarra v, double lato) => Semantics(
    button: true, selected: v.attiva, label: v.titolo, excludeSemantics: true,
    child: Tooltip(
      message: v.titolo,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: v.onTap,
          borderRadius: BorderRadius.circular(14),
          child: Center(child: Image.asset(v.attiva ? v.iconaAttiva : v.icona, width: lato, height: lato, fit: BoxFit.contain)),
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
        padding: EdgeInsets.only(bottom: sotto * .6),
        child: LayoutBuilder(builder: (context, c) {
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
          final larghezzaMin = scomparti.map((s) => (s[1] - s[0]) * w).reduce((x, y) => x < y ? x : y);
          // icona grande quanto lo permette il riquadro (un po' di respiro sopra e sotto), mai oltre 40 punti
          final lato = [(basso - alto) * .86, larghezzaMin * .7, 40.0].reduce((x, y) => x < y ? x : y);
          return SizedBox(
            width: w, height: h,
            child: Stack(children: [
              Positioned.fill(child: Image.asset(cinque ? percorsoCinque : percorsoQuattro, fit: BoxFit.fill)),
              for (var i = 0; i < voci.length; i++)
                Positioned(
                  left: scomparti[i][0] * w, width: (scomparti[i][1] - scomparti[i][0]) * w,
                  top: alto, height: basso - alto,
                  child: _voce(voci[i], lato),
                ),
              if (cinque)
                Positioned(
                  left: _cammeo.left * w, top: _cammeo.top * h, width: _cammeo.width * w, height: _cammeo.height * h,
                  child: Center(child: centro),
                ),
            ]),
          );
        }),
    );
  }
}
