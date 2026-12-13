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
    // grafica nuova: simbolo e scritta dorati dipinti (sul tema scuro, quello del gioco)
    final dipinto = chiaro ? null : GraficaNuova.se('assets/grafica/marchio/${scritta ? 'logo_scritta' : 'logo_simbolo'}.png');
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
