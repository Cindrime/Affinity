import 'package:flutter/services.dart';
import 'aspetto_remoto.dart';

/// Grafica nuova (dicembre 2026). Le immagini del rifacimento grafico entrano nell'app solo con la
/// build che le porta (tool/grafica_nuova.py); finché non ci sono, ogni punto del gioco usa la
/// grafica di prima. Un'immagine conta come presente anche se arriva da «Modifica aspetto».
class GraficaNuova {
  static Set<String> _presenti = const {};

  /// Legge una volta l'elenco degli asset dentro l'app (all'avvio, prima della prima schermata).
  static Future<void> carica() async {
    try {
      _presenti = (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets().toSet();
    } catch (_) {
      _presenti = const {};
    }
  }

  /// C'è questa immagine (nell'app o dal pannello admin)?
  static bool c(String percorso) => _presenti.contains(percorso) || AspettoRemoto.immagine(percorso) != null;

  /// L'immagine nuova se c'è, altrimenti quella di prima.
  static String o(String nuova, String vecchia) => c(nuova) ? nuova : vecchia;

  /// L'immagine nuova se c'è, altrimenti null (il chiamante disegna quello che c'era prima).
  static String? se(String nuova) => c(nuova) ? nuova : null;

  /// Striscia dei banner (Party, finali, Home): quella dipinta se c'è, altrimenti quella Studio di prima.
  static String banner(String id) => o('assets/grafica/studio/banner/$id.jpg', 'assets/studio/banner/$id.webp');
}
