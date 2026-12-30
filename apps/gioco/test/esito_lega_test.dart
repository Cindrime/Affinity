import 'dart:async';
import 'dart:convert';

import 'package:aehtra_core/aehtra_core.dart';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/dati_account.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'classica_indizi_test.dart' show preparaGioco;

const _coda = 'affinity-coda-v1';
http.Response _conferma(int n) => http.Response(
    jsonEncode({
      'ok': true,
      'contata': true,
      'punti': 531,
      'guadagno': n,
      'posizionePrima': 12,
      'posizioneDopo': 9
    }),
    200);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
      'La Lega riceve una sola volta l’abilità aggiornata, anche dopo una resa',
      (t) async {
    final giocate = <Map<String, dynamic>>[], movimenti = <String>[];
    final server = MockClient((req) async {
      if (req.url.path.endsWith('/lega-partita')) {
        final r = jsonDecode(req.body);
        giocate.add(r);
        return _conferma(r['risolta'] ? 60 : 2);
      }
      if (req.url.path.endsWith('/partita-esito')) {
        movimenti.add(jsonDecode(req.body)['partita']);
        return http.Response(
            '{"ok":true,"xp":0,"monete":0,"saldo":{"monete":120,"xp":0}}', 200);
      }
      return http.Response('{}', 200);
    });
    final g = await preparaGioco(t, server: server);
    g.account
      ..token = 'uno'
      ..codice = 'A'
      ..economiaAttiva = true;
    g.progressi.dopoSalvataggio = null;
    await t.runAsync(() => http.runWithClient(() async {
          for (var i = 0; i < 2; i++) {
            final e = g.catalogo.base[i];
            final p = Partita(e, g.sasd);
            if (i == 0) {
              p.prova(e.parola);
            } else {
              p.prova('prova', valutazione: Affinita(12.0, 'prova'));
              p.arrenditi();
            }
            final prima = g.progressi.livelloOnesto;
            final r = await Future.wait([g.fine(p), g.fine(p)]);
            expect(r.first, same(r.last));
            final esito = await r.first.esitoLega!;
            await r.first.conferma!;
            expect(esito, (
              guadagno: i == 0 ? 60 : 2,
              posizionePrima: 12,
              posizioneDopo: 9
            ));
            expect(giocate, hasLength(i + 1));
            expect(movimenti, hasLength(i + 1));
            final j = giocate.last;
            expect(j['elo'], g.progressi.livelloOnesto);
            expect(j['elo'], isNot(prima));
            expect(j['partita'], movimenti.last);
            expect(j['lingua'], e.lingua);
            expect(j['tentativi'], 1);
            expect(DateTime.parse(j['quando']).isUtc, isTrue);
          }
          final e = g.catalogo.base[2];
          final r =
              await g.fine(Partita(e, g.sasd)..arrenditi(), avventura: true);
          await r.conferma!;
          expect(r.esitoLega, isNull);
          expect(giocate, hasLength(2));
        }, () => server));
  });

  group('Ricevute e reinvii', () {
    late SharedPreferences p;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      p = await SharedPreferences.getInstance();
      await DatiAccount.allinea(p, 'A');
    });

    Account crea() =>
        Account(p, Server(base: 'https://prova.invalid'), Progressi(p))
          ..token = 'uno'
          ..codice = 'A';
    Map<String, dynamic> partita(int i) => {
          'partita': 'enigma-$i',
          'quando': '2027-01-03T22:59:59.000Z',
          'lingua': 'de',
          'tentativi': i
        };

    test('La risposta legacy non viene confusa con un accredito o con uno zero',
        () async {
      final risposte = [
        '{"ok":true,"contata":true,"punti":531}',
        '{"ok":true,"contata":false,"guadagno":0}',
        '{"ok":true,"contata":true,"guadagno":15,"posizioneDopo":-2}',
      ];
      await http.runWithClient(() async {
        final a = crea();
        expect(await a.esitoLega(partita(1)), isNull);
        expect(await a.esitoLega(partita(2)),
            (guadagno: 0, posizionePrima: null, posizioneDopo: null));
        expect(await a.esitoLega(partita(3)),
            (guadagno: 15, posizionePrima: null, posizioneDopo: null));
      },
          () => MockClient(
              (req) async => http.Response(risposte.removeAt(0), 200)));
    });

    test(
        'Coda offline, riavvio e due chiusure concorrenti conservano lingua, data e destinatario delle ricevute',
        () async {
      final dati = <Map<String, dynamic>>[];
      final entrata = Completer<void>(), sblocco = Completer<void>();
      await http.runWithClient(() async {
        final a = crea();
        expect(await a.esitoLega(partita(1)), isNull);
        expect(p.getStringList(_coda), hasLength(1));
        final b = crea();
        final seconda = b.esitoLega(partita(2));
        await entrata.future.timeout(const Duration(seconds: 3));
        final terza = b.esitoLega(partita(3));
        final ripresa = b.svuotaCoda();
        expect(p.getStringList(_coda), hasLength(3));
        sblocco.complete();
        expect((await seconda)?.guadagno, 20);
        expect((await terza)?.guadagno, 30);
        expect(await ripresa, 0);
        expect(dati.map((j) => j['partita']),
            ['enigma-1', 'enigma-1', 'enigma-2', 'enigma-3']);
        expect(dati.first, dati[1]);
        expect(dati.first['lingua'], 'de');
        expect(dati.first['quando'], partita(1)['quando']);
      },
          () => MockClient((req) async {
                final j = jsonDecode(req.body);
                dati.add(j);
                if (dati.length == 1) return http.Response('{}', 503);
                if (dati.length == 2) {
                  entrata.complete();
                  await sblocco.future;
                }
                return _conferma(j['tentativi'] * 10);
              }));
    });

    test(
        'Una risposta tardiva non attribuisce punti o svuota la coda del nuovo profilo',
        () async {
      final entrata = Completer<void>(), sblocco = Completer<void>();
      final token = <String>[];
      await http.runWithClient(() async {
        final a = crea();
        final prima = a.esitoLega(partita(1));
        await entrata.future.timeout(const Duration(seconds: 3));
        await DatiAccount.passaA(p, 'B');
        a
          ..token = 'due'
          ..codice = 'B';
        expect((await a.esitoLega(partita(2)))?.guadagno, 20);
        sblocco.complete();
        expect(await prima, isNull);
        expect(token, ['Bearer uno', 'Bearer due']);
        expect(p.getStringList(_coda), isEmpty);
        await DatiAccount.passaA(p, 'A');
        expect(p.getStringList(_coda), hasLength(1));
      },
          () => MockClient((req) async {
                token.add(req.headers['authorization']!);
                if (token.length == 1) {
                  entrata.complete();
                  await sblocco.future;
                }
                return _conferma(20);
              }));
    });
  });
}
