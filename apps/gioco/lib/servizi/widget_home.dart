import 'dart:io' show File, Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:home_widget/home_widget.dart';

/// Widget «Daily» sulla schermata Home dell'iPhone (proposta F7).
///
/// L'app scrive nel gruppo condiviso solo quattro valori (serie, ultimo Daily giocato,
/// scudi, tema della settimana) e chiede a iOS di ridisegnare il widget SOLO quando uno
/// di questi cambia: niente timer, niente rete dal widget, niente aggiornamenti in
/// background. Il widget da solo cambia aspetto una volta al giorno, a mezzanotte.
/// La parte iOS sta in ios_extra/AllusiveWidget (aggiunta alla build da build-gioco).
class WidgetHome {
  static const gruppo = 'group.com.affinityla.affinity';

  /// Gruppo condiviso davvero concesso all'app. Chi installa il file .ipa (AltStore, Sideloadly…)
  /// a volte rinomina il gruppo aggiungendo un codice: lo si legge dal profilo dentro l'app,
  /// come fa anche il widget, così app e widget parlano sempre nello stesso posto.
  static String _gruppoConcesso() {
    try {
      final app = File(Platform.resolvedExecutable).parent.path;
      final testo = String.fromCharCodes(File('$app/embedded.mobileprovision').readAsBytesSync());
      final blocco = RegExp(r'application-groups</key>\s*<array>(.*?)</array>', dotAll: true).firstMatch(testo)?.group(1) ?? '';
      for (final m in RegExp(r'<string>([^<]+)</string>').allMatches(blocco)) {
        final g = m.group(1)!.trim();
        if (g.startsWith(gruppo)) return g;
      }
    } catch (_) {}
    return gruppo;
  }
  static const nomeIos = 'AllusiveDaily';

  static String? _ultimo;
  static bool _pronto = false;

  static bool get _attivo => !kIsWeb && Platform.isIOS && !Platform.environment.containsKey('FLUTTER_TEST');

  static Future<void> aggiorna({required int serie, String? ultimaDaily, required int scudi, String? tema}) async {
    if (!_attivo) return;
    final firma = '$serie|$ultimaDaily|$scudi|$tema';
    if (firma == _ultimo) return;
    try {
      if (!_pronto) {
        await HomeWidget.setAppGroupId(_gruppoConcesso());
        _pronto = true;
      }
      await Future.wait([
        HomeWidget.saveWidgetData<int>('serie', serie),
        HomeWidget.saveWidgetData<String>('ultimaDaily', ultimaDaily ?? ''),
        HomeWidget.saveWidgetData<int>('scudi', scudi),
        HomeWidget.saveWidgetData<String>('tema', tema ?? ''),
      ]);
      await HomeWidget.updateWidget(iOSName: nomeIos);
      _ultimo = firma;
    } catch (_) {
      // senza gruppo condiviso (installazione che non lo concede) il widget mostra solo «Daily di oggi»
    }
  }
}
