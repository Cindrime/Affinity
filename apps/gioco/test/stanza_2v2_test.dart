// 2 contro 2 e Battaglia (dicembre 2026, build 639): ogni parola veniva mandata al server
// (affinita-tentativo) e, se il server non rispondeva, la partita diceva «Percentuali non disponibili»
// a ogni tentativo: nessuna parola valeva. Un giocatore finto gioca un round come in una stanza,
// nelle 6 lingue, con il server che non risponde e (in italiano) con il server che risponde.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Percorsi extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  final String d;
  _Percorsi(this.d);
  @override
  Future<String?> getApplicationSupportPath() async => d;
  @override
  Future<String?> getApplicationDocumentsPath() async => d;
  @override
  Future<String?> getTemporaryPath() async => d;
}

const _lingue = ['it', 'en', 'es', 'pt', 'fr', 'de'];
final _giochi = <String, Gioco>{};
var _serverGuasto = true;
var _chiamateAffinita = 0;

final _server = MockClient((r) async {
  final p = r.url.path;
  if (p == '/api/affinita/disponibilita') return http.Response('{"privata":true}', 200);
  if (p == '/api/acc/affinita-tentativo') {
    _chiamateAffinita++;
    if (_serverGuasto) return http.Response(jsonEncode({'errore': 'Percentuale temporaneamente indisponibile. Riprova.'}), 503);
    return http.Response(jsonEncode({'privata': true, 'sessione': 's', 'punteggio': 42.5, 'esatta': false}), 200);
  }
  if (p == '/api/acc/stanza-mossa') return http.Response('{"ok":true}', 200);
  return http.Response('{}', 404);
});

Future<void> _scrivi(WidgetTester tester, String parola) async {
  final t = tester.widget<Tastiera>(find.byType(Tastiera).first);
  for (final c in parola.split('')) { t.onLettera(c); }
  await tester.pump(const Duration(milliseconds: 50));
  tester.widget<Tastiera>(find.byType(Tastiera).first).onInvio();
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final (lingua, guasto) in [for (final l in _lingue) (l, true), ('it', false)]) {
    testWidgets('2 contro 2 [$lingua] server ${guasto ? 'che non risponde' : 'che risponde'}', (tester) => http.runWithClient(() async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final testi = lingua == 'it' ? const <String, String>{} : {
        for (final e in (jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync()) as Map<String, dynamic>).entries)
          if (!e.key.startsWith('@') && e.value is String && (e.value as String).isNotEmpty) e.key: e.value as String};
      if (!_giochi.containsKey(lingua)) {
        final casa = Directory.systemTemp.createTempSync('affinity-2v2-$lingua');
        PathProviderPlatform.instance = _Percorsi(casa.path);
        if (lingua != 'it') {
          final d = Directory('${casa.path}/gioco/motore-v1/$lingua')..createSync(recursive: true);
          for (final f in ['vocabolario.txt', 'vettori.bin']) {
            File('../../data/motore/$lingua/$f').copySync('${d.path}/$f');
          }
        }
        SharedPreferences.setMockInitialValues({
          'affinity-percorso-ospite-solo': 10, 'affinity-percorso-ospite-vittorie': 10, 'allusive-lingua': lingua,
          'affinity-account-v1': jsonEncode({'token': 'prova', 'nick': 'prova'}),
        });
        Lingua.perProve(lingua, testi);
        await tester.runAsync(() async { _giochi[lingua] = await Gioco.carica(); });
      }
      Lingua.perProve(lingua, testi);
      final g = _giochi[lingua]!;
      g.affinitaPrivataAttiva = true;
      expect(g.account.registrato, isTrue);
      _serverGuasto = guasto;
      _chiamateAffinita = 0;
      // come stanze.dart: un enigma del catalogo libero, partita classica a tempo
      final enigma = g.catalogo.liberi.where((e) => !e.parola.contains(' ')).first;
      final parole = [for (final e in g.catalogo.liberi) if (!e.parola.contains(' ') && e.id != enigma.id) e.parola]..shuffle(math.Random(3));
      final mosse = <Partita>[];
      await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: temaAffinity, home: SchermataPartita(
        gioco: g, enigma: enigma, modo: Modo.classic, titolo: '2 CONTRO 2 · 1/3',
        limite: const Duration(seconds: 120),
        onMossa: mosse.add,
        onFine: (_) {},
      )));
      await tester.pump(const Duration(milliseconds: 600));
      for (final p in parole.take(4)) { await _scrivi(tester, p); }
      final avviso = tr('Percentuali non disponibili per questa parola. Riprova tra poco.');
      expect(find.text(avviso), findsNothing, reason: 'la parola non viene accettata');
      final tentativi = mosse.isEmpty ? 0 : mosse.last.tentativi.length;
      // ignore: avoid_print
      print('[$lingua] ${guasto ? 'guasto' : 'ok'}: enigma ${enigma.parola}, chiamate server $_chiamateAffinita, '
          'tentativi validi $tentativi: ${mosse.isEmpty ? '' : mosse.last.tentativi.map((t) => '${t.parola} ${t.percentuale}').join(', ')}');
      expect(tentativi, greaterThanOrEqualTo(3), reason: 'servono almeno 3 parole valide su 4');
      if (lingua != 'it') expect(_chiamateAffinita, 0, reason: 'fuori dall\'italiano il server italiano non deve decidere');
      if (lingua == 'it' && guasto) expect(_chiamateAffinita, 1, reason: 'dopo un errore il round continua sul telefono');
      if (!guasto) expect(mosse.last.tentativi.every((t) => t.percentuale == 42.5), isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }, () => _server));
  }
}
