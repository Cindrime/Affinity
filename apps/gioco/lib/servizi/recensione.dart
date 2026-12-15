import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../versione.dart';

/// Richiesta di recensione sull'App Store (proposta F5).
///
/// In un momento felice, alla chiusura della fine di un Daily vinto, l'app chiede una valutazione con la
/// finestra di sistema di Apple: solo dalla quinta partita in poi e solo se il giocatore ha una serie Daily
/// di almeno 3 giorni oppure ha vinto almeno 3 Daily; al massimo una volta per versione dell'app.
/// Non dipende MAI dal voto dato in «Invia un parere» (Apple e Google vietano di filtrare le recensioni).
/// Apple stessa la mostra al massimo 3 volte l'anno e mai a chi le ha spente nelle impostazioni,
/// quindi il giocatore non viene mai disturbato in partita né più spesso di così.
class Recensione {
  Recensione._();
  // Stesso identificativo di APP_STORE_PREDEFINITO in eco/imbuto.js.
  // Su Android il plugin usa il nome del pacchetto installato.
  static Future<void> apriNegozio() => InAppReview.instance.openStoreListing(appStoreId: "6844633164");

  static const vittorieMinime = 3;
  static const serieMinima = 3;
  static const partiteMinime = 5;
  static const _chiaveVinti = 'recensione-daily-vinti';
  static const _chiaveVersione = 'recensione-chiesta-versione';

  /// Per le prove: sostituisce la chiamata ad Apple.
  @visibleForTesting
  static Future<void> Function()? chiediPerProva;

  /// Da chiamare quando si chiude la fine di un Daily risolto. Vero se ha chiesto la recensione.
  /// [partite] sono le partite giocate in tutto, [serie] la serie Daily di adesso.
  static Future<bool> dailyVinto({SharedPreferences? prefs, String? versione, int partite = partiteMinime, int serie = 0}) async {
    if (chiediPerProva == null && (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS)) return false;
    try {
      final p = prefs ?? await SharedPreferences.getInstance();
      final vinti = (p.getInt(_chiaveVinti) ?? 0) + 1;
      await p.setInt(_chiaveVinti, vinti);
      if (partite < partiteMinime) return false;
      if (vinti < vittorieMinime && serie < serieMinima) return false;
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
