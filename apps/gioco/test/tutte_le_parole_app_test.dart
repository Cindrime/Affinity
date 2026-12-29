import 'dart:convert';
import 'dart:io';

import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/dati.dart';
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

/// Tutte le parole (29/12/2026): una parola che il telefono non ha si chiede al server mentre si gioca.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('parola solo del server: vale come la più simile, si chiede una volta, senza rete come prima', (tester) async {
    final dir = Directory.systemTemp.createTempSync('parole');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dir.path);
    SharedPreferences.setMockInitialValues({});
    Gioco.cercaNelleProve = true;
    addTearDown(() => Gioco.cercaNelleProve = false);
    final chieste = <String>[];
    final finto = MockClient((r) async {
      if (!r.url.path.startsWith('/api/parola/')) return http.Response('{}', 404);
      final p = Uri.decodeComponent(r.url.path.split('/').last);
      chieste.add(p);
      if (p == 'senzarete') throw const SocketException('spenta');
      final j = p == 'ghiacciaiolo' ? {'nota': true, 'voce': p, 'somiglia': 'ghiacciaio', 'sospetta': false} : {'nota': false};
      return http.Response.bytes(utf8.encode(jsonEncode(j)), 200);
    });
    await http.runWithClient(() async {
      final g = (await tester.runAsync(Gioco.carica))!;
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
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(seconds: 1));
      }

      await scrivi('ghiacciaiolo');
      expect(find.textContaining('Non conosco'), findsNothing);
      expect(find.textContaining(RegExp('ghiacciaiolo', caseSensitive: false)), findsWidgets);
      expect(g.sasd.valuta(e, 'ghiacciaiolo').percentuale, g.sasd.valuta(e, 'ghiacciaio').percentuale);
      await scrivi('senzarete');
      expect(find.textContaining('«senzarete»? Forse'), findsWidgets);
      await scrivi('xqzwkkj');
      expect(find.textContaining('Non conosco'), findsWidgets);
      await scrivi('gatto'); // la conosce il telefono: nessuna domanda al server
      expect(chieste, ['ghiacciaiolo', 'senzarete', 'xqzwkkj']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 2));
    }, () => finto);
  });
}
