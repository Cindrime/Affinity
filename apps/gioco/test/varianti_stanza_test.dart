import 'dart:convert';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/schermate/round_stanza.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

Map<String, dynamic> stato(String variante) => {
      'codice': '12345',
      'modo': variante == 'intesa' ? '2v2' : 'battaglia',
      'round': 0,
      'totale': variante == 'intesa' ? 3 : 5,
      'variante': variante,
      'finito': false,
      'resta': 112,
      'attesa': 0,
      'giocatori': [
        {'nick': 'io', 'io': true, 'squadra': 'A', 'punti': 0},
        {'nick': 'orione', 'squadra': 'B', 'punti': 0},
        {'nick': 'luna', 'squadra': 'A', 'punti': 0},
        {'nick': 'vega', 'squadra': 'B', 'punti': 0}
      ],
      if (variante == 'intesa')
        'intesa': {
          'indici': [0, 2, 4],
          'tentativi': [],
          'finito': false
        },
      if (variante == 'bluff')
        'bluff': {
          'fase': 'scelta',
          'secondi': 22,
          'dichiarati': [],
          'finito': false
        },
    };

Future<void> chiudi(WidgetTester t) async {
  expect(t.takeException(), isNull);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 5));
}

Future<void> tocca(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
  await t.pump(const Duration(milliseconds: 210));
}

Future<void> scrivi(WidgetTester t, String parola) async {
  final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
  for (final c in parola.split('')) {
    tastiera.onLettera(c);
  }
  tastiera.onInvio();
  tastiera.onInvio();
  await t.pump();
  await t.pump(const Duration(milliseconds: 150));
}

void main() {
  for (final variante in ['intesa', 'bluff']) {
    testWidgets('Crea e annuncia solo la variante scelta · $variante',
        (t) async {
      Map? dati;
      final s = stato(variante)..['round'] = -1;
      final g =
          await apriVista(t, 'it', (g) => SchermataStanze(gioco: g), (r) async {
        if (r.url.path.endsWith('/stanza-crea')) dati = jsonDecode(r.body);
        return http.Response(jsonEncode({'ok': true, 'stanza': s}), 200);
      }, registrato: true);
      final titolo =
          variante == 'intesa' ? '2 contro 2 · Intesa' : 'Battaglia · Bluff';
      await t.scrollUntilVisible(find.text(titolo), 130,
          scrollable: find.byType(Scrollable).first);
      await tocca(t, find.text(titolo));
      expect(dati?['variante'], variante);
      expect(dati?['varianti'], true);
      final ids = (dati!['enigmi'] as List).toSet();
      expect(ids, hasLength(s['totale']));
      for (final id in ids) {
        expect(g.catalogo.liberi.firstWhere((e) => e.id == id).inTutteLeLingue,
            isTrue);
      }
      expect(find.text(titolo), findsOneWidget);
      expect(find.text(variante == 'intesa' ? regoleIntesa : regoleBluff),
          findsOneWidget);
      await chiudi(t);
    });
  }

  testWidgets('Intesa, indizi distinti e un solo passaggio confermato',
      (t) async {
    final s = stato('intesa');
    final mosse = <Map>[];
    final g = await apriVista(t, 'it', (g) {
      s['enigma'] = g.catalogo.liberi.first.id;
      return SchermataStanze(gioco: g, codiceIniziale: '12345');
    }, (r) async {
      final dati = jsonDecode(r.body);
      if (r.url.path.endsWith('/stanza-entra')) expect(dati['varianti'], true);
      if (r.url.path.endsWith('/stanza-mossa')) {
        mosse.add(dati);
        if (dati['azione'] == 'passa') {
          s['intesa']['inviata'] = dati['parola'];
        } else {
          s['intesa']['tentativi'] = [dati['parola']];
          s['intesa']['ultimo'] = {'parola': dati['parola'], 'best': 33.3};
        }
      }
      return http.Response(jsonEncode({'ok': true, 'stanza': s}), 200);
    }, registrato: true);
    final indizi = g.catalogo.liberi.first.indizi;
    expect(find.text(indizi[0]), findsOneWidget);
    expect(find.text(indizi[2]), findsOneWidget);
    for (final i in [1, 3, 4]) {
      expect(find.text(indizi[i]), findsNothing);
    }
    await scrivi(t, 'mare');
    expect(mosse, hasLength(1));
    expect(mosse.first['round'], 0);
    expect(mosse.first['enigma'], s['enigma']);
    expect(mosse.first['parola'], 'mare');
    await tocca(t, find.text('mare'));
    expect(mosse, hasLength(1));
    await tocca(t, find.text('Conferma'));
    expect(mosse, hasLength(2));
    expect(mosse.last['azione'], 'passa');
    expect(mosse.last['parola'], 'mare');
    expect(find.byType(ActionChip), findsNothing);
    s['intesa']['ricevuta'] = 'ponte';
    s['resta'] = 20;
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(find.text('Hai ricevuto «ponte»'), findsOneWidget);
    expect(find.text(indizi[4]), findsOneWidget);
    s['round'] = 1;
    s['intesa'] = {
      'indici': [1, 3, 4]
    };
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(find.text('Hai ricevuto «ponte»'), findsNothing);
    expect(find.text(indizi[0]), findsNothing);
    expect(find.text(indizi[1]), findsOneWidget);
    await chiudi(t);
  });
  for (final scelta in ['rischia', 'indizio']) {
    testWidgets(
        'Bluff, segreto fino alla rivelazione, risposta unica · $scelta',
        (t) async {
      final s = stato('bluff');
      final mosse = <Map>[];
      final g = await apriVista(t, 'it', (g) {
        s['enigma'] = g.catalogo.liberi.first.id;
        return SchermataStanze(gioco: g, codiceIniziale: '12345');
      }, (r) async {
        if (r.url.path.endsWith('/stanza-mossa')) {
          final dati = jsonDecode(r.body);
          mosse.add(dati);
          if (dati['azione'] == 'finale') {
            s['bluff']['finito'] = true;
            s['bluff']['risolta'] = false;
          } else {
            s['bluff']['scelta'] = dati['azione'];
          }
        }
        return http.Response(jsonEncode({'ok': true, 'stanza': s}), 200);
      }, registrato: true);
      final terzo = g.catalogo.liberi.first.indizi[2];
      expect(find.byType(Tastiera), findsNothing);
      expect(find.text(terzo), findsNothing);
      await tocca(t, find.textContaining(scelta == 'rischia' ? '+15' : '+10'));
      expect(mosse.single['azione'], scelta);
      expect(find.byType(Tastiera), findsNothing);
      expect(find.textContaining('@vega'), findsNothing);
      s['bluff']['fase'] = 'finale';
      s['bluff']['dichiarati'] = ['orione', 'vega'];
      await t.pump(const Duration(seconds: 3));
      await t.pump();
      expect(find.textContaining('@vega'), findsOneWidget);
      expect(find.text(terzo),
          scelta == 'rischia' ? findsNothing : findsOneWidget);
      expect(find.byType(Tastiera), findsOneWidget);
      await scrivi(t, 'nave');
      expect(mosse, hasLength(2));
      expect(mosse.last['azione'], 'finale');
      expect(mosse.last['parola'], 'nave');
      expect(mosse.last.containsKey('best'), false);
      expect(find.byType(Tastiera), findsNothing);
      expect(find.text(scelta == 'rischia' ? '−5 pt' : '0 pt'), findsOneWidget);
      expect(find.byType(RoundStanza), findsOneWidget);
      await chiudi(t);
    });
  }

  testWidgets('Bluff ripristina una risposta già ricevuta dopo errore di rete',
      (t) async {
    final s = stato('bluff');
    s['bluff'] = {'fase': 'finale', 'scelta': 'indizio', 'dichiarati': []};
    var invii = 0;
    await apriVista(t, 'it', (g) {
      s['enigma'] = g.catalogo.liberi.first.id;
      return SchermataStanze(gioco: g, codiceIniziale: '12345');
    }, (r) async {
      if (r.url.path.endsWith('/stanza-mossa')) {
        invii++;
        s['bluff']['finito'] = true;
        s['bluff']['risolta'] = true;
        return http.Response('{}', 503);
      }
      return http.Response(jsonEncode({'ok': true, 'stanza': s}), 200);
    }, registrato: true);
    await scrivi(t, 'candela');
    expect(invii, 1);
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(find.text('Hai trovato la parola'), findsOneWidget);
    expect(find.text('+10 pt'), findsOneWidget);
    expect(find.byType(Tastiera), findsNothing);
    expect(invii, 1);
    await chiudi(t);
  });
  testWidgets(
      'Bluff segue lo spareggio del server e mostra la penalità senza doppio segno',
      (t) async {
    final s = stato('bluff')
      ..addAll({
        'finito': true,
        'vince': 'io',
        'ordine': ['io', 'vega', 'orione', 'luna'],
        'esiti': [
          {
            'round': 0,
            'righe': [
              {
                'nick': 'luna',
                'valore': 0,
                'risolta': false,
                'scelta': 'rischia',
                'punti': -5
              },
            ]
          }
        ]
      });
    final g = await apriVista(t, 'it', (g) {
      s['esiti'][0]['enigma'] = g.catalogo.liberi.first.id;
      return SchermataStanze(gioco: g, prova: s);
    }, (r) async => http.Response('{}', 503), registrato: true);
    t.view.physicalSize = const Size(430, 932);
    await t.pump();
    expect(
        t.getTopLeft(find.byKey(const ValueKey<dynamic>('vega'))).dy,
        lessThan(
            t.getTopLeft(find.byKey(const ValueKey<dynamic>('orione'))).dy));
    await t.scrollUntilVisible(find.text('-5 pt'), 90,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('+-5 pt'), findsNothing);
    expect(find.text('La parola è «${g.catalogo.liberi.first.parola}».'),
        findsOneWidget);
    await chiudi(t);
  });
}
