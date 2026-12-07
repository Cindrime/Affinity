import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../versione.dart';

/// Richiesta di recensione sull'App Store (proposta F5).
///
/// Dopo il terzo Daily vinto (contati sul telefono), alla chiusura della fine partita, l'app chiede
/// una valutazione con la finestra di sistema di Apple: al massimo una volta per versione dell'app.
/// Apple stessa la mostra al massimo 3 volte l'anno e mai a chi le ha spente nelle impostazioni,
/// quindi il giocatore non viene mai disturbato in partita né più spesso di così.
class Recensione {
  Recensione._();

  static const vittorieMinime = 3;
  static const _chiaveVinti = 'recensione-daily-vinti';
  static const _chiaveVersione = 'recensione-chiesta-versione';

  /// Per le prove: sostituisce la chiamata ad Apple.
  @visibleForTesting
  static Future<void> Function()? chiediPerProva;

  /// Da chiamare quando si chiude la fine di un Daily risolto. Vero se ha chiesto la recensione.
  static Future<bool> dailyVinto({SharedPreferences? prefs, String? versione}) async {
    if (chiediPerProva == null && (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS)) return false;
    try {
      final p = prefs ?? await SharedPreferences.getInstance();
      final vinti = (p.getInt(_chiaveVinti) ?? 0) + 1;
      await p.setInt(_chiaveVinti, vinti);
      if (vinti < vittorieMinime) return false;
      final v = versione ?? (await VersioneApp.installata)?.versione;
      if (v == null || p.getString(_chiaveVersione) == v) return false;
      if (chiediPerProva != null) {
        await chiediPerProva!();
      } else {
        final store = InAppReview.instance;
        if (!await store.isAvailable()) return false;
        await store.requestReview();
      }
      await p.setString(_chiaveVersione, v);
      return true;
    } catch (_) {
      return false;
    }
  }
}
