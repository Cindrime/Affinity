import 'dart:convert';
import 'dart:io' show Directory, File, Platform;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:home_widget/home_widget.dart';
import 'package:path_provider_foundation/path_provider_foundation.dart';

/// Widget di Allusive sulla schermata Home dell'iPhone.
///
/// * «Daily» (proposta F7, 7/12 con il primo indizio): serie, stato del Daily di oggi e il
///   PRIMO indizio dell'enigma del giorno nella lingua del giocatore (il più vago: non svela
///   la parola). Tocco → affinity://daily.
/// * «Detective» (7/12/2026): le copertine di 3 casi (quello in corso, poi i nuovi, poi i già
///   letti, come la vetrina del gioco). Tocco su una copertina → affinity://caso/caso-N.
///
/// Dentro un widget iOS non si può fare lo swipe: i due widget si mettono in pila (Smart
/// Stack) e si scorre tra l'uno e l'altro.
///
/// Batteria: l'app scrive nel gruppo condiviso solo quando qualcosa cambia e chiede a iOS di
/// ridisegnare SOLO quel widget. Niente timer, niente rete dal widget, niente lavoro in
/// background. Le copertine si copiano nel gruppo una volta (e di nuovo al massimo una volta
/// al giorno, se l'admin le ha rifatte). La parte iOS sta in ios_extra/AllusiveWidget.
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
    } catch (_) { /* Un widget non disponibile non deve impedire di aprire il gioco. */ }
    return gruppo;
  }

  static String? _gruppoScelto;
  static String get _gruppo => _gruppoScelto ??= _gruppoConcesso();

  /// Devono coincidere con i `kind` in AllusiveWidget.swift.
  static const nomeIos = 'AllusiveDaily';
  static const nomeDetectiveIos = 'AllusiveDetective';

  static String? _ultimo;
  static bool _pronto = false;

  static bool get attivo => !kIsWeb && Platform.isIOS && !Platform.environment.containsKey('FLUTTER_TEST');

  static Future<bool> _prepara() async {
    if (_pronto) return true;
    await HomeWidget.setAppGroupId(_gruppo);
    return _pronto = true;
  }

  /// Il testo che il widget mostra come primo indizio: una riga pulita, senza a capo né spazi doppi.
  @visibleForTesting
  static String indizioPerWidget(List<String> indizi) {
    if (indizi.isEmpty) return '';
    return indizi.first.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static Future<void> aggiorna({
    required int serie,
    String? ultimaDaily,
    required int scudi,
    String? tema,
    String? indizio,
    String? giornoIndizio,
    String lingua = 'it',
  }) async {
    if (!attivo) return;
    final firma = '$serie|$ultimaDaily|$scudi|$tema|$indizio|$giornoIndizio|$lingua';
    if (firma == _ultimo) return;
    try {
      await _prepara();
      await Future.wait([
        HomeWidget.saveWidgetData<int>('serie', serie),
        HomeWidget.saveWidgetData<String>('ultimaDaily', ultimaDaily ?? ''),
        HomeWidget.saveWidgetData<int>('scudi', scudi),
        HomeWidget.saveWidgetData<String>('tema', tema ?? ''),
        HomeWidget.saveWidgetData<String>('indizio', indizio ?? ''),
        HomeWidget.saveWidgetData<String>('giornoIndizio', giornoIndizio ?? ''),
        HomeWidget.saveWidgetData<String>('lingua', lingua),
      ]);
      await HomeWidget.updateWidget(iOSName: nomeIos);
      _ultimo = firma;
    } catch (_) {
      // senza gruppo condiviso (installazione che non lo concede) il widget mostra solo «Daily di oggi»
    }
  }

  /// I 3 casi del widget Detective, nell'ordine della vetrina: quello in corso, poi i nuovi
  /// (non ancora aperti su questo telefono), poi i già letti. Solo i casi pronti (caso-N).
  @visibleForTesting
  static List<({String id, String titolo, String stato})> scegliCasi(
    List<Map<String, dynamic>> elenco, {
    Set<String> giocati = const {},
    ({String id, String titolo})? inCorso,
    int quanti = 3,
  }) {
    final valido = RegExp(r'^caso-\d+$');
    final fuori = <({String id, String titolo, String stato})>[];
    final visti = <String>{};
    void metti(String id, String titolo, String stato) {
      if (fuori.length >= quanti || !valido.hasMatch(id) || !visti.add(id)) return;
      fuori.add((id: id, titolo: titolo.trim(), stato: stato));
    }

    if (inCorso != null) metti(inCorso.id, inCorso.titolo, 'corso');
    for (final x in elenco) {
      final id = x['id']?.toString() ?? '';
      if (!giocati.contains(id)) metti(id, (x['titolo'] ?? '').toString(), 'nuovo');
    }
    for (final x in elenco) {
      metti(x['id']?.toString() ?? '', (x['titolo'] ?? '').toString(), 'letto');
    }
    return fuori;
  }

  static const _rinnovoCopertine = Duration(hours: 24);
  static String? _firmaCasi;
  static DateTime? _quandoCopertine;

  /// Aggiorna il widget Detective. [scarica] porta i byte di una copertina (null se manca).
  /// Ridisegna solo se i casi scelti sono cambiati, o se le copertine hanno più di un giorno
  /// (l'età si legge dal file, così riaprire l'app non le riscarica).
  static Future<void> aggiornaCasi(
    List<({String id, String titolo, String stato})> casi,
    Future<Uint8List?> Function(String id) scarica, {
    String lingua = 'it',
  }) async {
    if (!attivo) return;
    final firma = '$lingua|${casi.map((c) => '${c.id}:${c.stato}:${c.titolo}').join('|')}';
    // nella stessa sessione si rifà il lavoro solo se i casi cambiano (o dopo un giorno)
    if (firma == _firmaCasi && _quandoCopertine != null && DateTime.now().difference(_quandoCopertine!) < _rinnovoCopertine) return;
    try {
      await _prepara();
      // le copertine vanno nel contenitore del gruppo, dove il widget le legge dal disco
      final base = await PathProviderFoundation().getContainerPath(appGroupIdentifier: _gruppo);
      final cartella = base == null ? null : Directory('$base/widget_casi');
      if (cartella != null && !cartella.existsSync()) cartella.createSync(recursive: true);
      final voci = <Map<String, String>>[];
      final tenuti = <String>{};
      var nuoveImmagini = false;
      for (final c in casi) {
        var file = '';
        if (cartella != null) {
          final f = File('${cartella.path}/${c.id}.img');
          // si riscarica solo se manca o ha più di un giorno (l'admin può averla rifatta)
          final vecchia = !f.existsSync() || DateTime.now().difference(f.lastModifiedSync()) > _rinnovoCopertine;
          if (vecchia) {
            final b = await scarica(c.id);
            if (b != null && b.isNotEmpty) {
              await f.writeAsBytes(b, flush: true);
              nuoveImmagini = true;
            }
          }
          if (f.existsSync()) file = '${c.id}.img';
        }
        tenuti.add('${c.id}.img');
        voci.add({'id': c.id, 'titolo': c.titolo, 'stato': c.stato, 'file': file});
      }
      // via le copertine dei casi che non sono più nel widget
      if (cartella != null) {
        for (final f in cartella.listSync().whereType<File>()) {
          if (!tenuti.contains(f.uri.pathSegments.last)) {
            try { f.deleteSync(); } catch (_) { /* La cache residua potrà essere rimossa alla prossima pulizia. */ }
          }
        }
      }
      final testo = jsonEncode({'lingua': lingua, 'casi': voci});
      final prima = await HomeWidget.getWidgetData<String>('casi');
      // stesso elenco e stesse immagini: il widget è già giusto, non lo si ridisegna
      if (testo != prima || nuoveImmagini) {
        await HomeWidget.saveWidgetData<String>('casi', testo);
        await HomeWidget.updateWidget(iOSName: nomeDetectiveIos);
      }
      _firmaCasi = firma;
      _quandoCopertine = DateTime.now();
    } catch (_) {
      // senza gruppo condiviso il widget Detective mostra «Apri il Detective» e il tocco funziona lo stesso
    }
  }
}
