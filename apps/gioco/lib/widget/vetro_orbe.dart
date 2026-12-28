import 'package:flutter/widgets.dart';

import '../servizi/catalogo_3d.dart';
import 'scultura_3d.dart';

/// Superficie di vetro sovrapposta alla scena della Home o dietro le cifre.
/// La scena resta dov'è anche durante il caricamento e in modalità Eco.
class VetroOrbe extends StatelessWidget {
  const VetroOrbe({super.key, this.trama, this.impulso = 0});

  final String? trama;
  final int impulso;

  @override
  Widget build(BuildContext context) {
    // Solo la skin effettivamente in uso (o in prova nel negozio). Le
    // illustrazioni di scena, compresi i temi stagionali, restano visibili
    // attraverso il vetro neutro. Una nuova skin senza GLB conserva il 2D.
    final immagine = trama?.replaceFirst('_trama.webp', '.webp');
    final skin =
        immagine != null && immagine.startsWith('assets/grafica/skin/');
    final modello = skin ? modelloPerImmagine(immagine) : null;
    if (skin && modello == null) return const SizedBox.expand();

    // Compensa il margine di sicurezza della camera ortografica. I fregi
    // dorati delle skin possono sporgere un poco oltre il disco di vetro.
    final scala = modello == null ? 1.13 : 1.23;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: FractionallySizedBox(
          widthFactor: scala,
          heightFactor: scala,
          child: Scultura3D(
            percorso: modello?.immagine ?? 'orbe:base',
            stile: Stile3D.orbe,
            impulso: impulso,
            alternativa: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
