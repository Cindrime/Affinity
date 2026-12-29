import 'dart:convert';
import 'dart:io';

import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/voce.dart';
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
  final String path;
  _Percorsi(this.path);
  @override
  Future<String?> getApplicationSupportPath() async => path;
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getTemporaryPath() async => path;
}

/// Parole composte nell'app (29/12/2026): l'elenco arriva dal server, resta sul telefono e si gioca dalla tastiera.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('«libero professionista» scritto coi tasti: con lo spazio, attaccato, dettato, senza rete', (tester) async {
    final dir = Directory.systemTemp.createTempSync('composti');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dir.path);
    SharedPreferences.setMockInitialValues({});
    final elenco = File('../../data/composti/it.json').readAsStringSync();
    final versione = (jsonDecode(elenco) as Map)['versione'];
    final richieste = <Uri>[];
    var rete = true;
    final finto = MockClient((r) async {
      if (!rete) throw const SocketException('spenta');
      if (!r.url.path.startsWith('/api/composti/')) return http.Response('{}', 404);
      richieste.add(r.url);
      if (r.url.queryParameters['v'] == '$versione') return http.Response('', 204);
      return http.Response.bytes(utf8.encode(elenco), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });
    Future<Gioco> carica() async => (await tester.runAsync(() => http.runWithClient(() async {
          final g = await Gioco.carica();
          await g.aggiornaComposti(prova: true);
          return g;
        }, () => finto)))!;

    var g = await carica();
    expect(g.sasd.composti, greaterThan(5000));
    expect(richieste.single.queryParameters, isEmpty);
    // seconda apertura: letto dal telefono, il server dice «uguale»
    g = await carica();
    expect(richieste.last.queryParameters['v'], '$versione');
    expect(g.sasd.composti, greaterThan(5000));
    // senza rete resta quello salvato
    rete = false;
    g = await carica();
    expect(g.sasd.composti, greaterThan(5000));

    expect(Voce.daInviare('Il libero professionista'), 'libero professionista');
    expect(Voce.daInviare('La candela.'), 'candela');

    final e = g.catalogo.tutti.firstWhere((x) => x.parola == 'montagna');
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, classica: true, libera: true)));
    await tester.pump(const Duration(seconds: 1));

    Future<void> scrivi(String t) async {
      final tasti = tester.widget<Tastiera>(find.byType(Tastiera).first);
      for (final l in t.split('')) {
        tasti.onLettera(l);
      }
      await tester.pump();
      tester.widget<Tastiera>(find.byType(Tastiera).first).onInvio();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 1));
    }

    await scrivi('libero professionista');
    expect(find.textContaining('Non conosco'), findsNothing);
    expect(find.textContaining(RegExp('libero professionista', caseSensitive: false)), findsWidgets);
    await scrivi('lunadimiele');
    expect(find.textContaining('Non conosco'), findsNothing);
    expect(find.textContaining(RegExp('luna di miele', caseSensitive: false)), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
  });
}
