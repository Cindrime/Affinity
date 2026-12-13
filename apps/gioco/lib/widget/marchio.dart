import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../servizi/lingua.dart';
import '../servizi/grafica_nuova.dart';

/// Simbolo e logotipo conservano i tracciati a ogni dimensione.
class MarchioAffinity extends StatelessWidget {
  final double altezza;
  final bool scritta;
  const MarchioAffinity({super.key, required this.altezza, this.scritta = false});

  @override
  Widget build(BuildContext context) {
    final chiaro = Theme.of(context).brightness == Brightness.light;
    final nome = scritta ? 'allusive' : 'segno';
    // grafica nuova: la scritta dorata dipinta (sul tema scuro, quello del gioco). Il simbolo resta sempre la
    // «A» di Allusive (regola fissa di Andrei, 13/12/2026): l'orbe dipinto (logo_simbolo) non la sostituisce più.
    final dipinto = chiaro || !scritta ? null : GraficaNuova.se('assets/grafica/marchio/logo_scritta.png');
    if (dipinto != null) {
      return Image.asset(dipinto, height: altezza * (scritta ? 1.5 : 1.25), fit: BoxFit.contain, alignment: Alignment.centerLeft,
          semanticLabel: tr('Allusive'));
    }
    return SvgPicture.asset(
      'assets/grafica/marchio/$nome${chiaro ? '_inchiostro' : ''}.svg',
      height: altezza, fit: BoxFit.contain, alignment: Alignment.centerLeft,
      semanticsLabel: tr('Allusive'),
    );
  }
}
