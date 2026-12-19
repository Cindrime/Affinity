import 'dart:convert';
import 'dart:io';

import 'package:affinity/servizi/dati.dart';
import 'package:affinity/widget/sfida_giorno.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Sfida del giorno (18/12/2026): la pastiglia in Home apre il foglio, la risposta sbagliata resta lì,
  // quella giusta dà le monete e la pastiglia sparisce. Il server qui è finto, quello vero ha le sue prove.
  testWidgets('Sfida del giorno: pastiglia, risposta sbagliata, risposta giusta', (tester) async {
    final dir = Directory.systemTemp.createTempSync('sfida-giorno');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dir.path);
    SharedPreferences.setMockInitialValues({});
    final chiamate = <String>[];
    var risolta = false;
    final server = MockClient((r) async {
      if (r.url.path == '/api/acc/sfida-giorno') {
        chiamate.add('${r.method} ${r.url.query} ${r.body}');
        if (r.method == 'GET') {
          return http.Response(jsonEncode({'giorno': '2026-12-19', 'lingua': 'it', 'istruzioni': 'Riordina le lettere.',
            'lettere': 'lnua', 'monete': 10, 'ritirato': risolta}), 200);
        }
        final b = jsonDecode(r.body) as Map<String, dynamic>;
        if (b['risposta'] == 'luna') { risolta = true; return http.Response('{"corretta":true,"monete":10}', 200); }
        return http.Response('{"corretta":false}', 200);
      }
      return http.Response('{}', 200);
    });
    final g = (await tester.runAsync(() => http.runWithClient(Gioco.carica, () => server)))!;
    g.account.token = 'prova';
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: SfidaGiornoHome(gioco: g))));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
      expect(find.textContaining('LNUA'), findsOneWidget);
      expect(chiamate.first, startsWith('GET lingua='));

      await tester.tap(find.byKey(const ValueKey('sfida-giorno-apri')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('sfida-giorno-risposta')), 'lnua');
      await tester.tap(find.byKey(const ValueKey('sfida-giorno-invia')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
      expect(find.text('Non è la parola giusta. Riprova!'), findsOneWidget);
      expect(chiamate.last, contains('"lingua":"it"'));

      await tester.enterText(find.byKey(const ValueKey('sfida-giorno-risposta')), 'luna');
      await tester.tap(find.byKey(const ValueKey('sfida-giorno-invia')));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sfida-giorno-risposta')), findsNothing);
      expect(find.textContaining('LNUA'), findsNothing);
      expect(find.textContaining('+10'), findsOneWidget); // avviso con le monete vinte
    }, () => server);
  });
}
