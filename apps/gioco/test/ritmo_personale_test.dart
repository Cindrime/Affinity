import 'dart:math';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/ritmo_personale.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';

import 'classica_indizi_test.dart' show preparaGioco;

Map<String, dynamic> esito(String id, bool vinta, {String lingua = 'it'}) => {
      'id': id,
      'm': 'classic',
      'libera': true,
      'l': lingua,
      'r': vinta,
      'i': 1,
      't': 2,
      'fascia': 1000,
      'tema': vinta ? 'mare' : 'bosco',
    };

final fatica = [esito('a', false), esito('b', false)];
final facili = [esito('c', true), esito('d', true), esito('e', true)];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AspettoRemoto.imposta());

  test(
      'Solo partite individuali recenti nella lingua corrente, senza rese vuote',
      () {
    for (final l in Enigma.lingueGioco) {
      final prima = esito('x', false, lingua: l);
      final seconda = esito('y', false, lingua: l);
      final ignora = [
        {...seconda, 'l': l == 'it' ? 'de' : 'it'},
        {...seconda, 'libera': false},
        {...seconda, 't': 0},
        {...seconda, 'm': 'daily'},
        {...seconda, 'i': '2'},
        {...seconda}..remove('libera'),
        prima,
      ];
      expect(RitmoPersonale.leggi([prima, ...ignora], l, 1000).passo,
          PassoPersonale.normale);
      expect(RitmoPersonale.leggi([prima, ...ignora, seconda], l, 1000).passo,
          PassoPersonale.recupero);
      expect(
          RitmoPersonale.leggi([...ignora, ...ignora, seconda], l, 1000).passo,
          PassoPersonale.normale);
    }
    expect(
        RitmoPersonale.leggi([
          {...facili.first, 'ripasso': true},
          ...facili
        ], 'it', 1000)
            .passo,
        PassoPersonale.normale);
    expect(
        RitmoPersonale.leggi([
          {...facili.first, 'fascia': 1150},
          ...facili
        ], 'it', 1000)
            .passo,
        PassoPersonale.respiro);
    expect(
        RitmoPersonale.leggi([
          {...facili.first, 't': 7, 'i': 4},
          ...fatica
        ], 'it', 1000)
            .passo,
        PassoPersonale.recupero);
  });

  test('A difficoltà uniforme conta il tema, dopo almeno due segnali concordi',
      () {
    final giu = RitmoPersonale.leggi([...fatica, ...facili], 'it', 1000);
    final su = RitmoPersonale.leggi([...facili, ...fatica], 'it', 1000);
    expect(giu.passo, PassoPersonale.recupero);
    expect(su.passo, PassoPersonale.slancio);
    expect(giu.fattore(1000, 'mare'), greaterThan(giu.fattore(1000, 'bosco')));
    expect(su.fattore(1000, 'bosco'), greaterThan(su.fattore(1000, 'mare')));
    expect(giu.fattore(1750, 'bosco'), greaterThan(0));
    expect(su.fattore(850, 'mare'), greaterThan(0));
  });

  testWidgets(
      'Sorteggio individuale, vincoli di categoria e interruttore, nessun effetto su duelli e Daily',
      (t) async {
    final g = await preparaGioco(t);
    final p = g.progressi;
    p.risolti.addAll(g.catalogo.classica);
    p.elo = 1000;
    g.catalogo.sostituisciAehtra([
      for (final d in ['easy', 'normal', 'hard', 'expert'])
        Enigma(
            id: d,
            parola: 'simulazione$d',
            indizi: const ['a', 'b', 'c'],
            autore: 'aehtra',
            portata: 'it',
            difficolta: d,
            categoria: 'prova',
            sottocategoria: d == 'expert' ? 'due' : 'uno')
    ]);
    g.catalogoFermi.add('expert');
    final daily = g.catalogo.daily(DateTime(2026, 12, 14)).id;
    final solo = g.prossimoSolo?.id;
    List<String> controlli() {
      final rng = Random(87);
      return [
        for (var i = 0; i < 10; i++) ...[
          g.enigmaDuello(rnd: rng).id,
          g.enigmaDuello(rnd: rng, classificata: true).id,
          g.enigmaPerTe(rnd: rng).id,
          g.enigmaPerTe(rnd: rng, categoria: 'prova', spostamento: -40).id,
        ],
      ];
    }

    final prima = controlli();
    for (final categoria in [false, true]) {
      List<String> estrai(List<Map<String, dynamic>> storico) {
        p.storico = storico;
        final rng = Random(981);
        return [
          for (var n = 0; n < 1000; n++)
            (categoria
                    ? g.enigmaPerTe(
                        rnd: rng, categoria: 'prova', sottocategoria: 'uno')
                    : g.classicaLibera(rnd: rng))
                .id
        ];
      }

      final base = estrai([]);
      final giu = estrai(fatica);
      final su = estrai(facili);
      int conta(List<String> l, String d) => l.where((x) => x == d).length;
      expect(giu.toSet(), {'easy', 'normal', 'hard'});
      expect(su.toSet(), {'easy', 'normal', 'hard'});
      expect(conta(giu, 'easy'), greaterThan(conta(base, 'easy') + 150));
      expect(conta(su, 'hard'), greaterThan(conta(base, 'hard') + 150));
      // ignore: avoid_print
      print(
          'Ritmo categoria=$categoria, 1000 estrazioni. Facili ${conta(base, "easy")} → ${conta(giu, "easy")}, difficili ${conta(base, "hard")} → ${conta(su, "hard")}');
      expect(controlli(), prima);
      AspettoRemoto.imposta(regole: {'funzioni.ritmo_personale': false});
      expect(estrai(fatica), base);
      expect(estrai(facili), base);
      AspettoRemoto.imposta();
    }
    expect(g.catalogo.daily(DateTime(2026, 12, 14)).id, daily);
    expect(g.prossimoSolo?.id, solo);
    expect(p.elo, 1000);
    p.segnaGiocato('easy');
    p.risolti.add('normal');
    expect(g.classicaLibera().id, 'hard');
    expect(g.enigmaPerTe(categoria: 'prova').id, 'hard');
  });

  testWidgets(
      'Lo storico salvato distingue le partite libere, il ripasso e le altre modalità',
      (t) async {
    final g = await preparaGioco(t,
        server: MockClient((req) async => http.Response('{}', 503)));
    final e = g.catalogo.base.first;
    Partita vinta() => Partita(e, g.sasd, difficolta: 'hard')
      ..prova(e.parola, valutazione: Affinita(100, e.parola, esatta: true));
    await t.runAsync(() async {
      await g.fine(vinta(), libera: true);
      await g.fine(vinta(), libera: true);
      await g.fine(vinta());
      await g.fine(vinta(), avventura: true, libera: true);
    });
    final riaperto = Progressi(g.prefs);
    final righe = riaperto.storico;
    expect(righe, hasLength(4));
    expect(righe.map((x) => x['libera']), [null, null, true, true]);
    expect(righe[2]['ripasso'], true);
    expect(righe[3]['ripasso'], isNull);
    expect(righe[3]['l'], e.lingua);
    expect(righe[3]['fascia'], 1150);
    riaperto.applica({});
    expect(riaperto.storico, isEmpty);
  });
}
