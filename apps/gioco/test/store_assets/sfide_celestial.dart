import 'dart:convert';

import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/widget/pista_duello.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';

/// Dati dimostrativi senza richieste a stanze o profili reali.
Future<void> sfideStore(WidgetTester tester, Gioco g,
    Future<void> Function(Widget) mostra, Future<void> Function(String) foto,
    {bool soloDuello = false}) async {
  // Riprendiamo il duello a metà partita. Entrambi i punteggi provengono
  // dalle ipotesi valutate dal motore locale nella lingua dello scatto.
  final lingua = g.linguaMotore;
  final enigma = g.catalogo.perId('gen-0081176623181d6a7881')!.inLingua(lingua);
  final parole = const {
    'it': ['luce', 'fuoco', 'fiamma', 'calore', 'torcia'],
    'en': ['light', 'fire', 'flame', 'heat', 'torch'],
    'de': ['Licht', 'Feuer', 'Flamme', 'Hitze', 'Fackel'],
    'fr': ['lumière', 'feu', 'flamme', 'chaleur', 'torche'],
    'es': ['luz', 'fuego', 'llama', 'calor', 'antorcha'],
    'pt': ['luz', 'fogo', 'chama', 'calor', 'tocha'],
  }[lingua]!;
  final io = Partita(enigma, g.sasd), rivale = Partita(enigma, g.sasd);
  parole.take(3).forEach(io.prova);
  parole.skip(3).forEach(rivale.prova);
  final partita = {
    'codice': '4219',
    'creato': DateTime.now().millisecondsSinceEpoch,
    'enigma': enigma.id,
  };
  final server = MockClient((req) async {
    final dati = switch (req.url.pathSegments.last) {
      'duello-stato' || 'duello-mossa' => {
          'duello': {
            ...partita,
            'iniziato': true,
            'vincitore': '',
            'io': {'nick': 'vega', 'best': io.migliore},
            'avversario': {'nick': 'lyra', 'best': rivale.migliore},
          }
        },
      'profilo-pubblico' => {'nick': 'lyra', 'ritratto': 'avatar_drago'},
      _ => null,
    };
    if (dati == null) return http.Response('{}', 404);
    return http.Response(jsonEncode(dati), 200,
        headers: {'content-type': 'application/json; charset=utf-8'});
  });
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
    gara.progressi.ritratto = 'avatar_volpe';
    await gara.prefs.setString(
        SchermataDuello.chiaveRipresa(gara),
        jsonEncode({
          ...partita,
          'indizi': 2,
          'parole': [
            for (final t in io.tentativi)
              {'parola': t.parola, 'affinita': t.percentuale},
          ],
        }));
    await mostra(SchermataDuello(gioco: gara, riprendi: true));
    final pista = tester.widget<PistaDuello>(find.byType(PistaDuello));
    expect(pista.rivale, '@lyra');
    expect(pista.mio, inExclusiveRange(0, 100));
    expect(pista.altro, inExclusiveRange(0, 100));
    await foto('03');
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    await gara.prefs.remove(SchermataDuello.chiaveRipresa(gara));
    server.close();
  }

  if (soloDuello) return;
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
