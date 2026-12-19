import 'dart:async';
import 'package:affinity/schermate/sociale.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets(
      'Un regalo confermato dopo la chiusura salva il saldo una volta sola',
      (t) async {
    final risposta = Completer<http.Response>();
    var invii = 0;
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (req.url.path.endsWith('/regala-monete')) {
        invii++;
        return risposta.future;
      }
      return http.Response('{}', 200);
    }));
    g.account.token = 'test';
    final saldo = g.progressi.monete;
    await t.pumpWidget(MaterialApp(
      theme: temaAffinity,
      home: SchermataProfiloPubblico(
        gioco: g,
        nick: 'luna',
        prova: const {'nick': 'luna', 'amico': true, 'gradoIndice': 0},
      ),
    ));
    await t.pumpAndSettle();
    final regala = find.byType(PulsanteOro);
    await t.ensureVisible(regala);
    await t.pump();
    await t.tap(regala);
    await t.pumpAndSettle();
    await t.tap(find.text('20 🪙'));
    await t.pumpAndSettle();
    expect(t.widget<PulsanteOro>(regala).onTap, isNull);
    expect(invii, 1);
    expect(g.progressi.monete, saldo);
    await t.pumpWidget(const SizedBox());
    risposta.complete(http.Response('{"ok":true}', 200));
    await t.pump();
    expect(g.progressi.monete, saldo - 20);
    expect(Progressi(g.prefs).monete, saldo - 20);
    await t.pump(const Duration(seconds: 5));
    expect(t.takeException(), isNull);
  });
}
