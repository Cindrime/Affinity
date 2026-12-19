import 'dart:async';
import 'dart:convert';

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
      'Un invio fallito conserva la bozza successiva e la chiave al ritentativo',
      (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() => serviziSurrexi.value = ServiziSurrexi.spenti);
    final risposta = Completer<http.Response>();
    final richieste = <Map>[];
    final g = await preparaGioco(t, server: MockClient((req) async {
      switch (req.url.path) {
        case '/api/surrexi-giocatori':
          return http.Response('{"chat":"monete"}', 200);
        case '/api/acc/aethra-stato':
          return http.Response('{"puoParlare":true,"crediti":12}', 200);
        case '/api/aethra-gioco/parla':
          richieste.add(jsonDecode(req.body) as Map);
          if (richieste.length == 1) return risposta.future;
          return http.Response('{"risposta":"Guarda la Luna."}', 200);
      }
      return http.Response('{}', 200);
    }));
    g.account.token = 'prova';
    serviziSurrexi.value = const ServiziSurrexi(chat: 'monete');
    await t.pumpWidget(
        MaterialApp(theme: temaAffinity, home: SchermataParlaAethra(gioco: g)));
    await t.pump();
    await t.pump();
    final campo = find.byType(TextField);
    await t.enterText(campo, 'Prima domanda');
    await t.tap(find.byTooltip('Invia'));
    await t.pump();
    await t.enterText(campo, 'Bozza successiva');
    risposta.complete(http.Response('', 502));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(t.widget<TextField>(campo).controller!.text, 'Bozza successiva');
    await t.ensureVisible(find.text('Riprova'));
    await t.tap(find.text('Riprova'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(richieste.length, 2);
    expect(richieste.last, richieste.first);
    expect(find.text('Guarda la Luna.'), findsOneWidget);
    expect(t.widget<TextField>(campo).controller!.text, 'Bozza successiva');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
