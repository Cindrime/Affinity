import 'dart:convert';
import 'package:affinity/schermate/costellazione_personale.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets(
      'La prima vittoria resta consultabile dopo la rivincita, altre 151 partite e il ritiro',
      (t) async {
    final g = await preparaGioco(t,
        server: MockClient((req) async => http.Response('{}', 503)));
    final p = g.progressi;
    const prova = Enigma(
        id: 'ritirato',
        parola: 'moon',
        lingua: 'en',
        indizi: ['one', 'two', 'three']);
    const ritorno =
        Enigma(id: 'ritirato', parola: 'luna', indizi: ['uno', 'due', 'tre']);
    final prima = Partita(prova, g.sasd)
      ..mostraIndizio()
      ..prova('star', valutazione: const Affinita(20, 'star'))
      ..prova('moon', valutazione: const Affinita(100, 'moon', esatta: true));
    final ripetuta = Partita(ritorno, g.sasd)
      ..prova('luna', valutazione: const Affinita(100, 'luna', esatta: true));
    await t.runAsync(() async {
      await Lingua.scegli('it');
      await g.fine(prima);
      await g.fine(ripetuta);
      for (var i = 0; i < 151; i++) {
        await g.fine(Partita(g.catalogo.base.first, g.sasd)..arrenditi());
      }
    });
    final riaperto = Progressi(g.prefs);
    expect(riaperto.storico, hasLength(150));
    expect(riaperto.storico.any((r) => r['id'] == 'ritirato'), isFalse);
    expect(riaperto.risolti, {'ritirato'});
    expect(riaperto.stelle.keys, ['ritirato']);
    final stella = riaperto.stelle['ritirato']!;
    expect(stella.prima, isTrue);
    expect(stella.parola, 'moon');
    expect(stella.lingua, 'en');
    expect(stella.tentativi, 2);
    expect(stella.indizi, 2);
    expect(DateTime.tryParse(stella.quando!), isNotNull);
    p.applica(riaperto.toJson());
    // Un secondo dispositivo con la vecchia versione ha la stessa vittoria,
    // ma nessuna informazione sulla lingua o sui secondi della data.
    g.account.riprendiPerProva({
      'dati': {
        'nativa': {
          'aggiornato': p.aggiornato + 1,
          'risolti': ['ritirato'],
          'storico': [
            {
              'id': 'ritirato',
              'r': true,
              'p': 'moon',
              'q': stella.quando!.substring(0, 16)
            },
          ],
        },
      },
    });
    expect(p.stelle['ritirato']!.prima, isTrue);
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        theme: temaAffinity, home: CostellazionePersonale(gioco: g)));
    await t.tap(find.text('Archivio'));
    await t.pumpAndSettle();
    await t.tap(find.text('moon'));
    await t.pumpAndSettle();
    expect(find.text('Prima vittoria'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('2 tentativi · 2 indizi'), findsOneWidget);
    expect(find.textContaining('Trovata il'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Migrazione dei soli dati documentati e fusione tra copie dello stesso profilo',
      (t) async {
    final g = await preparaGioco(t);
    final p = g.progressi;
    p.applica({
      'risolti': ['a', 'b'],
      'punti': 100,
      'storico': [
        {'id': 'a', 'r': true, 'p': 'replay', 'q': '2026-03-03'},
        {
          'id': 'a',
          'r': true,
          'p': 'originale',
          'q': '2026-03-01',
          't': 5,
          'i': 3
        },
        {'id': 'a', 'r': false, 'p': 'sconfitta'},
        {'id': 'estraneo', 'r': true, 'p': 'estraneo'},
        {'r': true, 'p': 'senza codice'},
      ],
    });
    expect(p.stelle.keys, ['a']);
    expect(p.stelle['a']!.parola, 'originale');
    expect(p.stelle['a']!.lingua, isNull);
    expect(p.stelle['a']!.prima, isFalse);
    void riprendi(int punti, String id) {
      g.account.riprendiPerProva({
        'dati': {
          'nativa': {
            'punti': punti,
            'risolti': [id],
            'storico': [
              {'id': id, 'q': '2026-03-05', 'r': true, 'p': id}
            ],
          }
        }
      });
    }

    riprendi(200, 'c');
    riprendi(30, 'd');
    riprendi(30, 'a');
    expect(p.punti, 200);
    expect(p.risolti, {'a', 'b', 'c', 'd'});
    expect(p.stelle.keys, unorderedEquals(['a', 'c', 'd']));
    expect(p.stelle['a']!.parola, 'originale');
    final copia = jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>;
    p.applica({});
    expect(p.stelle, isEmpty);
    expect(p.risolti, isEmpty);
    p.applica(copia);
    expect(p.stelle['a']!.tentativi, 5);
    expect(p.stelle['a']!.prima, isFalse);
    expect(p.stelle.containsKey('b'), isFalse);
  });
}
