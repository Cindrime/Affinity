import 'dart:async';

import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'ripasso_tornei_online_a_test.dart' show torneoDiProva;

void main() {
  testWidgets(
      'Torneo, pausa con richiesta in volo e recupero singolo al ritorno',
      (t) async {
    final transizione = t.binding.handleAppLifecycleStateChanged;
    transizione(AppLifecycleState.resumed);
    addTearDown(() => transizione(AppLifecycleState.resumed));
    final lenta = Completer<http.Response>();
    var letture = 0;
    await apriVista(t, 'it', (g) => SchermataTorneoOnline(gioco: g, id: 'test'),
        (req) async {
      if (!req.url.path.endsWith('/torneo-stato'))
        return http.Response('{}', 200);
      if (++letture == 1) return lenta.future;
      return torneoDiProva();
    }, registrato: true);
    expect(letture, 1);
    transizione(AppLifecycleState.paused);
    await t.pump(const Duration(seconds: 2));
    transizione(AppLifecycleState.resumed);
    await t.pump();
    expect(letture, 1);
    lenta.complete(http.Response('{}', 503));
    await t.pump();
    await t.pump();
    expect(letture, 2);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text(tr('Regole')), 120,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(tr('Riprova')), findsNothing);
    expect(find.text(tr('Regole')), findsOneWidget);
    transizione(AppLifecycleState.paused);
    await t.pump(const Duration(minutes: 5));
    expect(letture, 2);
    transizione(AppLifecycleState.resumed);
    await t.pump();
    expect(letture, 3);
    await t.pump(const Duration(seconds: 4));
    expect(letture, 4);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 8));
    expect(letture, 4);
  });

  testWidgets(
      'Torneo, dopo due errori si rallenta fino alla prima risposta valida',
      (t) async {
    var letture = 0;
    await apriVista(t, 'it', (g) => SchermataTorneoOnline(gioco: g, id: 'test'),
        (req) async {
      if (!req.url.path.endsWith('/torneo-stato'))
        return http.Response('{}', 200);
      if (++letture <= 2) return http.Response('{}', 503);
      return torneoDiProva();
    }, registrato: true);
    await t.pump(const Duration(seconds: 4));
    expect(letture, 2);
    await t.pump(const Duration(seconds: 4));
    expect(letture, 2);
    await t.pump(const Duration(seconds: 4));
    expect(letture, 3);
    await t.pump(const Duration(seconds: 4));
    expect(letture, 4);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Un cambio account invalida la risposta e arresta le letture',
      (t) async {
    final lenta = Completer<http.Response>();
    var letture = 0;
    final g = await apriVista(
        t, 'it', (g) => SchermataTorneoOnline(gioco: g, id: 'test'),
        (req) async {
      if (!req.url.path.endsWith('/torneo-stato'))
        return http.Response('{}', 200);
      letture++;
      return lenta.future;
    }, registrato: true);
    expect(letture, 1);
    g.account.token = 'altra-sessione';
    lenta.complete(torneoDiProva());
    await t.pump();
    await t.pumpAndSettle();
    expect(find.text(tr('Sessione scaduta: accedi di nuovo.')), findsOneWidget);
    expect(find.text(tr('Caricamento…')), findsNothing);
    await t.pump(const Duration(seconds: 20));
    expect(letture, 1);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });
}
