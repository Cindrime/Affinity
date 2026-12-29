import 'dart:async';
import 'dart:typed_data';

import 'package:affinity/servizi/dati.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

final motore = Sasd.daDati(vocabolario: 'mare', vettori: Uint8List(4));

Partita gioca(String id,
    {bool vinta = true,
    int indizi = 1,
    int tentativi = 1,
    bool daily = false,
    int extra = 0}) {
  final e = Enigma(
      id: id,
      parola: 'mare',
      indizi: const ['uno', 'due', 'tre', 'quattro', 'cinque']);
  final p = Partita(e, motore, modo: daily ? Modo.daily : Modo.classic);
  for (var i = 1; i < indizi; i++) {
    p.mostraIndizio();
  }
  for (var i = 0; i < extra; i++) {
    p.mostraExtra();
  }
  for (var i = 1; i < tentativi; i++) {
    p.prova('test$i', valutazione: Affinita(12.0, 'test$i'));
  }
  if (vinta) {
    p.prova('mare');
  } else {
    p.arrenditi();
  }
  return p;
}

void main() {
  test(
      'Punti, stelle e monete previsti prima della soluzione coincidono con la resa finale',
      () {
    const basi = {
      'easy': 50,
      'normal': 100,
      'hard': 200,
      'expert': 350,
      'legendary': 500,
      'mythic': 750,
      'impossible': 1000
    };
    for (final fascia in basi.entries) {
      for (final (n, fattore) in [
        (1, 2.0),
        (2, 1.5),
        (3, 1.5),
        (4, 1.25),
        (5, 1.25),
        (6, 1.0),
        (10, 1.0),
        (11, 0.9),
        (20, 0.9),
        (21, 0.8)
      ]) {
        for (var i = 1; i <= 5; i++) {
          for (var extra = 0; extra <= (i == 5 ? 3 : 0); extra++) {
            for (final vinta in [true, false]) {
              final gara = Partita(
                  Enigma(
                      id: 'x',
                      parola: 'mare',
                      indizi: const ['uno', 'due', 'tre', 'quattro', 'cinque']),
                  motore,
                  difficolta: fascia.key);
              for (var k = 1; k < i; k++) {
                gara.mostraIndizio();
              }
              for (var k = 0; k < extra; k++) {
                gara.mostraExtra();
              }
              for (var k = 1; k < n; k++) {
                gara.prova('test$k', valutazione: Affinita(12.0, 'test$k'));
              }
              expect(gara.extraSvelati, extra);
              final anteprima = gara.anteprimaPremio();
              if (vinta) {
                gara.prova('mare');
                expect(gara.tentativi.length, n);
                final punti = (fascia.value *
                        ((6 - i) / 5) *
                        fattore *
                        [1.0, .8, .65, .5][extra])
                    .round();
                expect(gara.punti, punti);
                expect((
                  punti: gara.punti,
                  stelle: gara.stelle,
                  monete: gara.monete
                ), anteprima);
              } else {
                gara.arrenditi();
                expect((gara.punti, gara.monete, gara.esperienza, gara.stelle),
                    (0, 0, 0, 0));
              }
            }
          }
        }
      }
    }
  });
  TestWidgetsFlutterBinding.ensureInitialized();
  late Progressi p;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    p = Progressi(await SharedPreferences.getInstance());
  });
  test('Il saldo stimato non è spendibile prima della conferma', () async {
    final conferma = Completer<int?>();
    final r = await p.registra(gioca('a'),
        saldoServer: true, accreditoPartita: conferma.future);
    print('IN ATTESA saldo=${p.monete} XP=${p.punti}');
    conferma.complete(0);
    expect((await r.conferma!).partita, 0);
    expect(p.monete, 120);
    expect(p.punti, 0);
  });
  test('Lo stesso oggetto partita chiuso due volte vale una partita', () async {
    final gara = gioca('b');
    await Future.wait([p.registra(gara), p.registra(gara)]);
    print(
        'DOPPIA CHIUSURA partite=${p.partite} vinte=${p.vittorie} Elo=${p.livelloOnesto}');
    expect((p.partite, p.vittorie, p.partiteElo), (1, 1, 1));
  });
  test(
      '600 partite, esiti e contabilità riconciliati dopo ogni turno e al riavvio',
      () async {
    int xp = 0, monete = 120, discrepanze = 0, vinte = 0;
    final risolte = <String>{};
    for (var i = 0; i < 600; i++) {
      final id = 'prova-${i % 180}';
      final vinta = (i + i ~/ 180) % 4 != 0;
      final indizi = 1 + i % 5;
      final n = 1 + i % 25;
      final partita = gioca(id, vinta: vinta, indizi: indizi, tentativi: n);
      final prima = p.livelloOnesto;
      final esito = await p.registra(partita);
      if (vinta) vinte++;
      if (esito.deltaElo != p.livelloOnesto - prima) discrepanze++;
      if (vinta && risolte.add(id)) {
        final liv = 1 + xp ~/ 400;
        xp += (100 - 15 * (indizi - 1) - (3 * (n - 1)).clamp(0, 30))
            .clamp(30, 100);
        monete += partita.monete;
        if (liv < 1 + xp ~/ 400) monete += ((liv + 1) % 10 == 0 ? 30 : 5);
      } else {
        expect((esito.esperienza, esito.totale), (0, 0));
      }
      expect((p.punti, p.monete), (xp, monete));
    }
    final copia = Progressi(await SharedPreferences.getInstance());
    print(
        '600 PARTITE vinte=$vinte sconfitte=${600 - vinte} uniche=${risolte.length} XP=$xp saldo=$monete scarti Elo=$discrepanze');
    expect((copia.partite, copia.vittorie, copia.punti, copia.monete),
        (600, vinte, xp, monete));
    expect(discrepanze, 0);
  });
  test('Una spesa negativa non aumenta le monete', () async {
    expect(await p.spendi(-10), isFalse);
    expect(p.monete, 120);
  });
}
