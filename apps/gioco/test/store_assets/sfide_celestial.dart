import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/servizi/dati.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Dati dimostrativi senza richieste a stanze o profili reali.
Future<void> sfideStore(
  WidgetTester tester,
  Gioco g,
  Future<void> Function(Widget) mostra,
  Future<void> Function(String) foto,
) async {
  final server = MockClient((_) async => http.Response('{}', 404));
  final gara = (await tester
      .runAsync(() => http.runWithClient(Gioco.carica, () => server)))!;
  gara.catalogo.usaLingua(g.linguaMotore);
  gara.sasd = g.sasd;
  gara.linguaMotore = g.linguaMotore;
  gara.account
    ..token = 'sessione-locale'
    ..codice = 'AFF-STORE'
    ..nick = 'vega'
    ..ratingServer = 1342;
  try {
    await mostra(SchermataDuello(gioco: gara));
    await foto('03');
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());

    server.close();
  }

  const nomi = [
    'vega',
    'lyra',
    'orion',
    'altair',
    'castor',
    'maia',
    'sirius',
    'deneb'
  ];
  await mostra(SchermataStanze(gioco: g, prova: {
    'modo': '2v2',
    'codice': '27541',
    'ioHost': true,
    'host': nomi.first,
    'round': -1,
    'totale': 3,
    'giocatori': [
      for (var i = 0; i < 4; i++)
        {
          'nick': nomi[i],
          'io': i == 0,
          'squadra': i.isEven ? 'A' : 'B',
          'punti': 0
        },
    ],
  }));
  await foto('04');

  // Cinque round. Vega passa dal terzo al primo posto nell'ultimo.
  const ordine = [
    [0, 6, 3, 5, 4, 7, 2, 1],
    [3, 2, 7, 6, 5, 1, 4, 0],
    [2, 6, 5, 4, 7, 1, 0, 3],
    [0, 1, 2, 5, 7, 6, 3, 4],
    [0, 3, 6, 4, 1, 5, 2, 7],
  ];
  const premi = [10, 8, 6, 5, 4, 3, 2, 1];
  const valori = [127, 122, 118, 110, 97, 81, 69, 53];
  int totale(int i) => ordine.fold(0, (v, r) => v + premi[r.indexOf(i)]);
  await mostra(SchermataStanze(gioco: g, prova: {
    'modo': 'battaglia',
    'round': 4,
    'totale': 5,
    'finito': true,
    'vince': nomi.first,
    'giocatori': [
      for (final (i, nick) in nomi.indexed)
        {'nick': nick, 'io': i == 0, 'punti': totale(i)},
    ],
    'esiti': [
      for (final (round, r) in ordine.indexed)
        {
          'round': round,
          'righe': [
            for (final (pos, i) in r.indexed)
              {'nick': nomi[i], 'valore': valori[pos], 'punti': premi[pos]},
          ]
        },
    ],
  }));
  await foto('05');
}
