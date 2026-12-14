import 'dart:convert';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:aehtra_core/aehtra_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final amici in [true, false]) {
    testWidgets(
        'Limite, successo e altro errore per ${amici ? "amici" : "club"}',
        (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final testo = amici
          ? 'Una delle due liste amici ha raggiunto il limite di 17.'
          : 'Il Club può avere al massimo 12 membri.';
      var stato = 409;
      final s = Server(
          base: 'https://example.org',
          client: MockClient((req) async => http.Response.bytes(
              utf8.encode(jsonEncode(stato == 200
                  ? {'ok': true}
                  : {'errore': stato == 409 ? testo : 'x'})),
              stato)));
      final a = Account(prefs, s, Progressi(prefs))..token = 'prova';
      final via = amici ? 'amico-aggiungi' : 'club-entra';
      final (_, e) = await a.acc(via, {});
      await t.pumpWidget(MaterialApp(home: Scaffold(body: const SizedBox())));
      ScaffoldMessenger.of(t.element(find.byType(Scaffold)))
          .showSnackBar(avvisoIscrizione(e!, amici: amici));
      await t.pumpAndSettle();
      expect(find.text(testo), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pump(const Duration(seconds: 8));
      await t.pumpAndSettle();
      stato = 200;
      expect((await a.acc(via, {})).$2, isNull);
      stato = 400;
      expect((await a.acc(via, {})).$2, 'x');
    });
  }
}
