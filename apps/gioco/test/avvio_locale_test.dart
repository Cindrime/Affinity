import 'package:affinity/schermate/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('Avvio locale fino al primo frame Home', (t) async {
    final tempo = Stopwatch()..start();
    final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 200)));
    final dati = tempo.elapsedMilliseconds;
    await t.pumpWidget(MaterialApp(home: SchermataHome(gioco: g)));
    tempo.stop();
    debugPrint('Avvio locale, dati ${dati}ms, Home ${tempo.elapsedMilliseconds}ms');
    expect(find.byType(SchermataHome), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('La cache della difficoltà viene letta una volta al primo uso', (t) async {
    final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 200)));
    await g.prefs.setString('affinity-difficolta', '{"test":{"livello":"A"}}');
    expect(g.difficoltaVere['test']?['livello'], 'A');
    await g.prefs.remove('affinity-difficolta');
    expect(g.difficoltaVere['test']?['livello'], 'A');
  });
}
