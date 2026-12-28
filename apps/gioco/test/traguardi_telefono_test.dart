import 'dart:async';
import 'dart:convert';
import 'package:aehtra_core/aehtra_core.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/dati_account.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences p;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    p = await SharedPreferences.getInstance();
    await DatiAccount.allinea(p, 'A');
  });
  Account conto() {
    final a = Account(p, Server(base: 'https://test.invalid'), Progressi(p))
      ..token = 'uno'
      ..codice = 'A'
      ..economiaAttiva = true;
    a.progressi.dopoSalvataggio = null;
    return a;
  }

  test('Record migliorati su due dispositivi, saldo della sola copia scelta',
      () {
    final a = conto();
    final g = a.progressi;
    g.applica({
      'risolti': ['a'],
      'avventura': {'a': 3},
      'recordMini': {'ponte': 8},
      'punti': 900,
      'monete': 50,
      'giorniDaily': {'2026-12-01': 2},
      'ultimaDaily': '2026-12-01',
      'serie': 2,
      'partite': 10
    });
    final altra = {
      'risolti': ['b'],
      'avventura': {'a': 1, 'b': 2},
      'recordMini': {'ponte': 6, 'svela': 3},
      'punti': 700,
      'monete': 25,
      'giorniDaily': {'2026-12-02': 3},
      'ultimaDaily': '2026-12-02',
      'serie': 3,
      'partite': 9,
      'aggiornato': 300
    };
    for (final copia in [false, true, true]) {
      g.ripristinaProfilo(altra, usaCopia: copia);
      expect(g.avventura, {'a': 3, 'b': 2});
      expect(g.risolti, {'a', 'b'});
      expect(g.recordMini, {'ponte': 8, 'svela': 3});
      expect(g.punti, 900);
      expect(g.partite, 10);
      expect(g.serieDaily, 3);
      expect(g.giorniDaily.length, 2);
      expect(g.monete, copia ? 25 : 50);
    }
  });
  test('Daily arretrato sulla stessa data e nuova serie dopo una pausa', () {
    final g = conto().progressi;
    g.applica({
      'ultimaDaily': '2026-12-20',
      'serie': 8,
      'giorniDaily': {'2026-12-20': 8}
    });
    g.ripristinaProfilo({
      'ultimaDaily': '2026-12-20',
      'serie': 2,
      'giorniDaily': {'2026-12-20': 2}
    }, usaCopia: true);
    expect(g.serieDaily, 8);
    expect(g.giorniDaily[g.ultimaDaily], 8);
    g.ripristinaProfilo({'ultimaDaily': '2026-12-24', 'serie': 1},
        usaCopia: false);
    expect(g.serieDaily, 1);
    expect(g.ultimaDaily, '2026-12-24');
  });

  test('La risposta del vecchio telefono arriva dopo il cambio di account',
      () async {
    final partito = Completer<void>(), via = Completer<void>();
    await http.runWithClient(() async {
      final a = conto();
      final richiesta = a.aggiorna();
      await partito.future;
      a
        ..token = 'due'
        ..codice = 'B'
        ..nick = 'nuovo';
      a.progressi.monete = 24;
      via.complete();
      await richiesta;
      expect(a.codice, 'B');
      expect(a.nick, 'nuovo');
      expect(a.progressi.monete, 24);
      expect(a.progressi.risolti, isEmpty);
    },
        () => MockClient((_) async {
              partito.complete();
              await via.future;
              return http.Response(
                  jsonEncode({
                    'profilo': {'codice': 'A', 'nick': 'vecchio'},
                    'economia': {'monete': 999},
                    'salvataggio': {
                      'dati': {
                        'nativa': {
                          'punti': 1000,
                          'risolti': ['privato']
                        }
                      }
                    }
                  }),
                  200);
            }));
  });
  test('Rete assente al movimento 201, uscita, riavvio e recupero in ordine',
      () async {
    const coda = 'affinity-coda-economia-v1';
    const extra = 'affinity-coda-economia-riserva-v1';
    await p.setStringList(coda, [
      for (var i = 0; i < 200; i++)
        jsonEncode({
          'r': 'partita-esito',
          'd': {'partita': 'giro-$i'}
        })
    ]);
    final invii = <String>[];
    var rete = false;
    await http.runWithClient(() async {
      final a = conto();
      expect(await a.partitaEsito({'partita': 'giro-200'}), isNull);
      expect(await a.partitaEsito({'partita': 'giro-201'}), isNull);
      expect(p.getStringList(coda), hasLength(200));
      expect(p.getStringList(extra), hasLength(2));
      await DatiAccount.passaA(p, 'B');
      expect(p.getStringList(coda), isNull);
      expect(p.getStringList(extra), isNull);
      await DatiAccount.passaA(p, 'A');
      rete = true;
      final nuovo = conto();
      await nuovo.svuotaCodaEconomia();
      expect(invii, [for (var i = 0; i <= 201; i++) 'giro-$i']);
      expect(p.getStringList(coda), isEmpty);
      expect(p.getStringList(extra), isEmpty);
      await nuovo.svuotaCodaEconomia();
      expect(invii.length, 202);
    },
        () => MockClient((r) async {
              if (!rete) return http.Response('', 503);
              invii.add(jsonDecode(r.body)['partita']);
              return http.Response('{"ok":true,"monete":0}', 200);
            }));
  });
  testWidgets(
      'Ricevuta reale, le quote recuperate sono già incluse e quelle differite non sono spendibili',
      (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final differito in [true, false]) {
      final r = await http.runWithClient(
          () => conto().ricevutaPartita({'partita': 'giro-1'}),
          () => MockClient((_) async => http.Response(
              jsonEncode({
                'ok': true,
                'monete': differito ? 0 : 14,
                'accantonate': differito ? 20 : 0,
                'recuperate': differito ? 0 : 14,
                'daRecuperare': differito ? 20 : 6
              }),
              200)));
      expect(r!.daRecuperare, differito ? 20 : 6);
      final premio = Ricompensa(
          monete: 20,
          conferma: Future.value(
              (partita: r.monete, daily: 0, livello: 0, dettaglio: r)));
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: PremioMonetePartita(premio: premio, anima: false))));
      await t.pump();
      expect(
          find.textContaining(
              differito ? 'messe da parte: 20' : 'incluse nel totale: 14'),
          findsOneWidget);
      expect(find.textContaining('Stima'), findsNothing);
      expect(t.takeException(), isNull);
    }
  });
}
