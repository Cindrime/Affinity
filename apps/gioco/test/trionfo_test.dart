import 'dart:convert';

import 'package:affinity/schermate/modalita.dart' show rimontaConfermata;
import 'package:affinity/schermate/prova.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/regia_esito.dart';
import 'package:affinity/widget/trionfo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  test('Il vincitore deve essere passato da dietro a davanti nel replay', () {
    final confermato = {
      'vincitore': 'Lyra',
      'replay': [
        [100, 0, 1200],
        [300, 1200, 1200],
        [350, 10000, 1200]
      ],
    };
    expect(rimontaConfermata(confermato, 'lyra'), isTrue);
    expect(rimontaConfermata(confermato, 'Vega'), isFalse);
    for (final m in [
      {'vincitore': '-'},
      {'annullato': true},
      {'replay': null},
      {
        'replay': [
          [100, 1000, 0],
          [300, 10000, 0]
        ]
      },
      {
        'replay': [
          [100, 0, 1000],
          [300, 6000, 1000],
          [301, 6000, 8000]
        ]
      },
      {
        'replay': [
          [100, 0, 1000],
          [99, 6000, 1000]
        ]
      },
    ]) {
      expect(rimontaConfermata({...confermato, ...m}, 'Lyra'), isFalse);
    }
  });

  test('In 2v2 un pari seguito da una vittoria non è una rimonta', () {
    List<Map> turni(String vincitori) => [
          for (final (i, vince) in vincitori.split('').indexed)
            {'round': i, 'vince': vince}
        ];
    expect(rimontaCoppia(turni('BAA'), 'A', 3), isTrue);
    expect(rimontaCoppia(turni('ABB'), 'B', 3), isTrue);
    for (final serie in ['-AA', 'ABA', 'BA-', 'BA', 'BAX', 'BAAA']) {
      expect(rimontaCoppia(turni(serie), 'A', 3), isFalse);
    }
  });

  for (final scena in Trionfo.values) {
    testWidgets('Un solo tocco salta e aziona il comando · ${scena.name}',
        (t) async {
      final prima = GraficaVfx.qualita.value;
      GraficaVfx.qualita.value = QualitaVfx.standard;
      addTearDown(() => GraficaVfx.qualita.value = prima);
      var tocchi = 0;
      await t.pumpWidget(MaterialApp(
        home: Center(
            child: SizedBox(
          width: 260,
          height: 136,
          child: RegiaEsito(
              child: Stack(children: [
            Positioned.fill(child: LuceTrionfo(scena, avversari: 9)),
            Center(
                child: GestureDetector(
                    onTap: () => tocchi++, child: const Text('Azione'))),
          ])),
        )),
      ));
      await t.pump(const Duration(milliseconds: 450));
      final pittura = find.descendant(
          of: find.byType(LuceTrionfo), matching: find.byType(CustomPaint));
      expect(pittura, findsOneWidget);
      await t.pump(const Duration(milliseconds: 600));
      expect(t.takeException(), isNull);
      await t.tap(find.text('Azione'));
      await t.pump();
      expect(tocchi, 1);
      expect(pittura, findsNothing);
      expect(t.binding.transientCallbackCount, 0);
    });
  }

  testWidgets('Eco a metà scena interrompe e non fa ripartire il trionfo',
      (t) async {
    final prima = GraficaVfx.qualita.value;
    GraficaVfx.qualita.value = QualitaVfx.standard;
    addTearDown(() => GraficaVfx.qualita.value = prima);
    await t.pumpWidget(const MaterialApp(
        home: RegiaEsito(child: LuceTrionfo(Trionfo.infinity))));
    await t.pump(const Duration(milliseconds: 210));
    final pittura = find.descendant(
        of: find.byType(LuceTrionfo), matching: find.byType(CustomPaint));
    expect(pittura, findsOneWidget);
    for (final q in [QualitaVfx.eco, QualitaVfx.standard]) {
      GraficaVfx.qualita.value = q;
      await t.pump();
      expect(pittura, findsNothing);
      expect(t.binding.transientCallbackCount, 0);
    }
  });

  for (final indice in [0, Progressi.gradi.length - 2]) {
    testWidgets('Prova superata · grado di partenza $indice', (t) async {
      await apriVista(t, 'it', (g) {
        g.progressi.gradoIndice = indice;
        return SchermataProva(gioco: g, esitiProva: const [true, true, true]);
      }, (_) async => http.Response('{}', 503));
      expect(t.widget<LuceTrionfo>(find.byType(LuceTrionfo)).scena,
          indice == 0 ? Trionfo.grado : Trionfo.infinity);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  for (final vincitore in ['Lyra', '-', 'Vega']) {
    testWidgets('Battaglia · vincitore $vincitore', (t) async {
      await apriVista(
          t,
          'it',
          (g) => SchermataStanze(gioco: g, prova: {
                'modo': 'battaglia',
                'round': 5,
                'finito': true,
                'vince': vincitore,
                'giocatori': [
                  {'nick': 'Lyra', 'io': true, 'punti': 24},
                  {'nick': 'Vega', 'punti': 24},
                  {'nick': 'Ada', 'punti': 18},
                ],
                'esiti': [],
              }),
          (_) async => http.Response('{}', 503));
      if (vincitore == 'Lyra') {
        final luce = t.widget<LuceTrionfo>(find.byType(LuceTrionfo));
        expect(luce.scena, Trionfo.battaglia);
        expect(luce.avversari, 2);
      } else {
        expect(find.byType(LuceTrionfo), findsNothing);
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  for (final posizione in [1, 2]) {
    testWidgets('Torneo · conta la posizione $posizione e non il premio',
        (t) async {
      await apriVista(t, 'it', (g) {
        g.account.nick = 'marta';
        return SchermataTorneoOnline(gioco: g, id: 'chiuso');
      }, (req) async {
        if (!req.url.path.endsWith('/torneo-stato'))
          return http.Response('{}', 200);
        return http.Response(
            jsonEncode({
              'torneo': {
                'id': 'chiuso',
                'formato': 'punteggio',
                'visibilita': 'pubblico',
                'stato': 'concluso',
                'iscritto': true,
                'posti': 4,
                'capienza': 8,
                'quota': 0,
                'montepremi': 0,
                'risultato': {
                  'classifica': [
                    {
                      'nick': 'marta',
                      'posizione': posizione,
                      'premio': posizione == 1 ? 0 : 20,
                      'risolti': 1
                    },
                  ]
                },
              }
            }),
            200);
      }, registrato: true);
      await t.scrollUntilVisible(find.text('Torneo concluso'), 80,
          scrollable: find.byType(Scrollable).first);
      await t.pump();
      expect(find.byType(LuceTrionfo),
          posizione == 1 ? findsOneWidget : findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
