import 'dart:async';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/schermate/amici.dart';
import 'package:affinity/schermate/parla_aethra.dart';
import 'package:affinity/servizi/disponibilita_aethra.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets(
      'Amici aggiorna amici e sfide ai due intervalli brevi e sospende le letture quando non visibile',
      (t) async {
    final chiamate = <String>[];
    final g = await preparaGioco(t, server: MockClient((req) async {
      final rotta = req.url.pathSegments.last;
      if (['amici', 'sfide', 'inviti'].contains(rotta)) chiamate.add(rotta);
      return http.Response('{}', 200);
    }));
    g.account.token = 'test';
    final nav = GlobalKey<NavigatorState>();
    await t.pumpWidget(MaterialApp(
        navigatorKey: nav,
        theme: temaAffinity,
        home: SchermataAmici(gioco: g)));
    await t.pump();
    expect(chiamate, unorderedEquals(['amici', 'sfide', 'inviti']));
    chiamate.clear();
    for (var i = 0; i < 2; i++) {
      await t.pump(const Duration(seconds: 20));
      await t.pump();
    }
    expect(chiamate, ['amici', 'sfide', 'amici', 'sfide']);
    chiamate.clear();
    await t.pump(const Duration(seconds: 20));
    await t.pump();
    expect(chiamate, unorderedEquals(['amici', 'sfide', 'inviti']));
    chiamate.clear();
    nav.currentState!
        .push(MaterialPageRoute<void>(builder: (_) => const SizedBox()));
    await t.pump();
    await t.pump(const Duration(seconds: 65));
    expect(chiamate, isEmpty);
    nav.currentState!.pop();
    await t.pump();
    await t.pump(const Duration(seconds: 21));
    expect(chiamate, ['amici', 'sfide']);
    chiamate.clear();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump(const Duration(seconds: 70));
    expect(chiamate, isEmpty);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(seconds: 21));
    expect(chiamate, ['amici', 'sfide']);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 70));
    expect(chiamate, ['amici', 'sfide']);
  });

  testWidgets(
      'Club unisce due ricerche identiche in corso e lascia cambiare filtro',
      (t) async {
    final prima = Completer<http.Response>();
    var ricerche = 0;
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (req.url.path.endsWith('/club-cerca') && ++ricerche == 1)
        return prima.future;
      return http.Response('{}', 200);
    }));
    g.account.token = 'test';
    await t.pumpWidget(
        MaterialApp(theme: temaAffinity, home: SchermataClub(gioco: g)));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final filtro = find.text('Aperti');
    await t.ensureVisible(filtro);
    await t.pump();
    await t.tap(filtro);
    await t.pump();
    final cerca = find.byIcon(Icons.search);
    await t.ensureVisible(cerca);
    await t.pump();
    await t.tap(cerca);
    await t.pump();
    expect(ricerche, 1);
    final posti = find.text('Con posti liberi');
    await t.ensureVisible(posti);
    await t.pump();
    await t.tap(posti);
    await t.pump();
    expect(ricerche, 2);
    prima.complete(http.Response('{}', 200));
    await t.pump();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets(
      'Surrexi usa la modalità locale solo fino alla conferma del server',
      (t) async {
    addTearDown(() => serviziSurrexi.value = ServiziSurrexi.spenti);
    final risposta = Completer<http.Response>();
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (req.url.path == '/api/surrexi-giocatori') return risposta.future;
      return http.Response('{"puoParlare":true,"crediti":12}', 200);
    }));
    g.account.token = 'test';
    serviziSurrexi.value = ServiziSurrexi.spenti;
    await g.prefs.setString('surrexi-servizi', '{"chat":"monete"}');
    await t.pumpWidget(
        MaterialApp(theme: temaAffinity, home: SchermataParlaAethra(gioco: g)));
    await t.pump();
    await t.pump();
    expect(find.byType(TextField), findsOneWidget);
    risposta.complete(http.Response('{"chat":"spenta"}', 200));
    await t.pump();
    await t.pump();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Surrexi è in viaggio'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  for (final modalita in ['spenta', 'monete']) {
    testWidgets('Surrexi da $modalita a monete legge lo stato una volta',
        (t) async {
      addTearDown(() => serviziSurrexi.value = ServiziSurrexi.spenti);
      var letture = 0;
      final g = await preparaGioco(t, server: MockClient((req) async {
        if (req.url.path == '/api/surrexi-giocatori')
          return http.Response('{"chat":"monete"}', 200);
        if (req.url.path == '/api/acc/aethra-stato') {
          letture++;
          return http.Response('{"puoParlare":true,"crediti":12}', 200);
        }
        return http.Response('{}', 200);
      }));
      g.account.token = 'test';
      serviziSurrexi.value = ServiziSurrexi(chat: modalita);
      await t.pumpWidget(MaterialApp(
          theme: temaAffinity, home: SchermataParlaAethra(gioco: g)));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(letture, 1);
      expect(find.byType(TextField), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 6));
    });
  }
}
