import 'dart:async';
import 'dart:convert';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/widget/ricompensa_esito.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;
import 'dart:typed_data';

import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/listino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AspettoRemoto.imposta());

  for (final valore in [null, 0, 1, 75, 1000]) {
    test('Daily con listino $valore, accredito e riepilogo una sola volta',
        () async {
      SharedPreferences.setMockInitialValues({});
      final p = Progressi(await SharedPreferences.getInstance());
      final prima = p.monete;
      final movimenti = <(String, int)>[];
      p.movimentoMonete = (voce, n, rif) async {
        movimenti.add((voce, n));
        return n;
      };
      AspettoRemoto.imposta(regole: {
        'listino': {
          'premi': {
            if (valore != null) ...{
              'daily-bonus': valore,
              'tutorial': valore,
              'enigma-personale': valore,
            }
          }
        }
      });
      expect(Listino.benvenuto, valore ?? 20);
      expect(Listino.personale, valore ?? 40);
      final e = Enigma(id: 'test', parola: 'mare', indizi: const ['acqua']);
      final motore = Sasd.daDati(vocabolario: 'mare', vettori: Uint8List(4));
      final oggi = DateTime(2026, 12, 14);
      Partita nuova() => Partita(e, motore, modo: Modo.daily)..prova(e.parola);
      final r = await p.registra(nuova(), oggiDaily: oggi);
      final premio = valore ?? 40;
      expect(r.bonusDaily, premio);
      expect(r.monete, greaterThan(0));
      expect(r.totale, r.monete + premio);
      expect(r.premioVideoDaily(saldoServer: true), r.totale.clamp(0, 300));
      expect(r.premioVideoDaily(saldoServer: false), r.totale);
      expect((await p.registra(nuova(), oggiDaily: oggi)).totale, 0);
      expect(p.monete, prima + r.totale);
      expect(movimenti, [if (premio > 0) ('daily-bonus', premio)]);
    });
  }
  test('Il video non duplica il premio del livello', () {
    const r = Ricompensa(monete: 28, bonusDaily: 40, bonusLivello: 30);
    expect(r.premioVideoDaily(saldoServer: true), 68);
  });

  testWidgets(
      'Saldo locale da ospite, stima in attesa, ricevuta parziale o zero, duplicato',
      (t) async {
    int invii = 0;
    final attesa = Completer<http.Response>();
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (!req.url.path.endsWith('/partita-esito'))
        return http.Response('{}', 200);
      invii++;
      if (invii == 1) return attesa.future;
      return http.Response(
          jsonEncode({
            'ok': true,
            if (invii == 2) 'monete': 0,
            if (invii > 2) 'duplicato': true,
            'saldo': {'monete': 615}
          }),
          200);
    }));
    final a = g.account;
    a.economiaAttiva = true;
    final enigma = g.catalogo.base.first;
    final partita = Partita(enigma, g.sasd)..prova(enigma.parola);
    expect(await a.partitaEsito({'partita': 'ospite'}), isNull);
    expect(invii, 0);
    a.token = 'account-di-prova';
    final premio = await g.progressi.registra(partita,
        saldoServer: true,
        accreditoPartita: a.partitaEsito({'partita': 'parziale'}));
    Future<void> mostra(Ricompensa r) async {
      await t.pumpWidget(MaterialApp(
          theme: temaAffinity,
          home: Scaffold(
              body: Center(
                  child: PremioMonetePartita(premio: r, anima: false)))));
      await t.pump();
    }

    await mostra(premio);
    expect(find.textContaining('Stima'), findsOneWidget);
    attesa.complete(
        http.Response('{"ok":true,"monete":5,"saldo":{"monete":615}}', 200));
    await t.pump();
    await t.pump();
    expect(find.textContaining('Stima'), findsNothing);
    expect(t.widget<MoneteEsito>(find.byType(MoneteEsito)).totale, 5);
    final attesaSuccessiva = Completer<AccreditiPartita>();
    await mostra(Ricompensa(monete: 19, conferma: attesaSuccessiva.future));
    expect(t.widget<MoneteEsito>(find.byType(MoneteEsito)).totale, 19);
    expect(find.textContaining('Stima'), findsOneWidget);
    attesaSuccessiva.complete((partita: 19, daily: 0, livello: 0, dettaglio: null));
    await t.pump();
    expect(g.progressi.monete, 615);
    expect(invii, 1);
    Future<Ricompensa> altra() async {
      final n = await a.partitaEsito({'partita': 'senza-premio'});
      return Ricompensa(
          monete: 30,
          conferma: Future.value((partita: n, daily: 0, livello: 0, dettaglio: null)));
    }

    await mostra(await altra());
    expect(find.text('Nessuna moneta accreditata'), findsOneWidget);
    await mostra(await altra());
    expect(find.textContaining('Stima'), findsOneWidget);
    expect(invii, 3);
    await mostra(const Ricompensa(monete: 20));
    expect(t.widget<MoneteEsito>(find.byType(MoneteEsito)).totale, 20);
    expect(find.textContaining('Stima'), findsNothing);
    a.token = null;
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  test('Video Daily, una sola richiesta e messaggio sulla ricevuta effettiva',
      () async {
    SharedPreferences.setMockInitialValues({});
    final p = Progressi(await SharedPreferences.getInstance());
    expect(await p.riscuotiVideoDaily(60, saldoServer: false), 60);
    for (final n in <int?>[0, null, 1, 13, 60]) {
      var invii = 0;
      final risposta = Completer<int?>();
      p.movimentoMonete = (voce, importo, rif) {
        expect(voce, 'video-daily');
        expect(importo, 60);
        invii++;
        return risposta.future;
      };
      final invio = p.riscuotiVideoDaily(60, saldoServer: true);
      risposta.complete(n);
      final ricevuta = await invio;
      expect(ricevuta, n);
      expect(invii, 1);
      expect(
          messaggioVideoDaily(60, ricevuta),
          switch (n) {
            null => 'Stima · +60 monete',
            0 => 'Nessuna moneta accreditata',
            1 => '+1 moneta',
            _ => '+$n monete',
          });
    }
  });
}
