import 'package:flutter/material.dart';
import '../servizi/grafica_nuova.dart';

/// Le cose che il giocatore guadagna o spende, con la loro immagine della grafica nuova.
enum Bottino { moneta, gettone, ticket, scudo, scrigno, regalo, coppa, medaglia, stella }

/// Dove sta l'immagine nuova di ogni ricompensa (stessa cartella dei lotti di grafica).
String percorsoRicompensa(Bottino r) => switch (r) {
      Bottino.moneta => 'assets/grafica/ricompense/moneta.png',
      Bottino.gettone => 'assets/grafica/ricompense/gettone.png',
      Bottino.ticket => 'assets/grafica/ricompense/ticket_torneo.png',
      Bottino.scudo => 'assets/grafica/ricompense/scudo_serie.png',
      Bottino.scrigno => 'assets/grafica/ricompense/scrigno_chiuso.png',
      Bottino.regalo => 'assets/grafica/ricompense/regalo.png',
      Bottino.coppa => 'assets/grafica/coppe/coppa_torneo.webp',
      Bottino.stella => 'assets/grafica/ricompense/stella_voto.png',
      Bottino.medaglia => 'assets/grafica/medaglie/medaglia_3.png',
    };

/// Icona di una ricompensa: l'immagine dipinta se c'è nella build (o dal pannello «Modifica aspetto»),
/// altrimenti l'icona di prima. [spenta] la mostra sbiadita (es. ticket non ancora guadagnato).
class IconaRicompensa extends StatelessWidget {
  final Bottino tipo;
  final double lato;
  final IconData ripiego;
  final Color colore;
  final bool spenta;
  const IconaRicompensa(this.tipo, {super.key, this.lato = 18, required this.ripiego, required this.colore, this.spenta = false});

  @override
  Widget build(BuildContext context) {
    final img = GraficaNuova.se(percorsoRicompensa(tipo));
    if (img == null) return Icon(ripiego, color: colore, size: lato);
    // le immagini dipinte hanno un po' di margine trasparente: un filo più grandi dell'icona
    final figura = Image.asset(img, width: lato * 1.25, height: lato * 1.25,
      cacheWidth: (lato * 1.25 * MediaQuery.devicePixelRatioOf(context)).ceil(), fit: BoxFit.contain);
    return spenta ? Opacity(opacity: .35, child: ColorFiltered(colorFilter: _grigio, child: figura)) : figura;
  }

  static const _grigio = ColorFilter.matrix(<double>[
    .33, .33, .33, 0, 0,
    .33, .33, .33, 0, 0,
    .33, .33, .33, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}

/// Medaglia del podio dipinta (0 = oro, 1 = argento, 2 = bronzo), se c'è nella build.
String? medagliaPodio(int posto) => GraficaNuova.se('assets/grafica/medaglie/medaglia_${3 - posto.clamp(0, 2)}.png');
