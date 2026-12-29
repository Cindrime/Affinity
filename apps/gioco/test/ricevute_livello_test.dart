import 'dart:async';
import 'dart:convert';

import 'package:aehtra_core/aehtra_core.dart';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/dati_account.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bilancio_partite_test.dart' show gioca;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    await DatiAccount.allinea(prefs, 'A');
  });

  Account crea() {
    final a =
        Account(prefs, Server(base: 'https://test.invalid'), Progressi(prefs))
          ..token = 'uno'
          ..codice = 'A'
          ..economiaAttiva = true;
    a.progressi.dopoSalvataggio = null;
    a.progressi.movimentoMonete =
        (voce, n, rif) => a.movimento(voce, n, rif: rif);
    return a;
  }

  for (final (inizio, assegnati, premio) in [
    (300, 0, 0),
    (300, 100, 5),
    (3400, 200, 30),
    (39500, 100, 0)
  ]) {
    test(
        'XP confermati $inizio + $assegnati, premio livello $premio una sola volta',
        () async {
      final richieste = <String>[];
      final entrata = Completer<void>();
      final risposta = Completer<http.Response>();
      final xp = inizio + assegnati;
      await http.runWithClient(() async {
        final a = crea();
        final p = a.progressi..punti = inizio;
        final esito = a.ricevutaPartita({'partita': 'giro-1'});
        final r = await p.registra(gioca('mare'),
            saldoServer: true,
            accreditoPartita: esito.then((r) => r?.monete),
            dettaglioPartita: esito);
        await entrata.future;
        expect((p.monete, p.punti), (120, inizio));
        expect(richieste, ['partita-esito']);
        risposta.complete(http.Response(
            jsonEncode({
              'ok': true,
              'monete': 0,
              'xp': assegnati,
              'saldo': {'monete': 120, 'xp': xp}
            }),
            200));
        final conferma = await r.conferma!.timeout(const Duration(seconds: 4));
        expect(conferma.partita, 0);
        expect(conferma.livello, premio);
        expect(conferma.dettaglio?.xp, assegnati);
        expect((p.monete, p.punti), (120 + premio, xp));
        expect(richieste, ['partita-esito', if (premio > 0) 'livello']);
        await a.svuotaCodaEconomia();
        expect(prefs.getStringList('affinity-coda-economia-v1'), isEmpty);
      },
          () => MockClient((req) async {
                final dati = jsonDecode(req.body);
                if (req.url.path.endsWith('/partita-esito')) {
                  richieste.add('partita-esito');
                  entrata.complete();
                  return risposta.future;
                }
                richieste.add(dati['voce']);
                expect(dati['rif'], '${1 + xp ~/ 400}');
                expect(dati['monete'], premio);
                return http.Response(
                    jsonEncode({
                      'ok': true,
                      'monete': premio,
                      'saldo': {'monete': 120 + premio, 'xp': xp}
                    }),
                    200);
              }));
    });
  }

  test('Risposta persa, riavvio e recupero della sola soglia originaria',
      () async {
    var rete = false;
    final richieste = <String>[];
    await http.runWithClient(() async {
      final a = crea();
      expect(await a.ricevutaPartita({'partita': 'rete-1'}), isNull);
      expect(a.progressi.monete, 120);
      rete = true;
      final b = crea();
      await b.svuotaCodaEconomia();
      expect(richieste, ['partita', 'partita', 'livello-4']);
      expect((b.progressi.punti, b.progressi.monete), (1650, 157));
      expect(prefs.getStringList('affinity-coda-economia-v1'), isEmpty);
    },
        () => MockClient((req) async {
              if (req.url.path.endsWith('/partita-esito')) {
                richieste.add('partita');
                return rete
                    ? http.Response(
                        '{"ok":true,"duplicato":true,"xpOriginali":100,"xpDopo":1240,"saldo":{"monete":152,"xp":1650}}',
                        200)
                    : http.Response('', 503);
              }
              final d = jsonDecode(req.body);
              richieste.add("${d['voce']}-${d['rif']}");
              return http.Response(
                  '{"ok":true,"monete":5,"saldo":{"monete":157,"xp":1650}}',
                  200);
            }));
  });

  test('Video Daily solo su importi confermati, senza livello né recuperi', () {
    const r = Ricompensa(monete: 32, bonusDaily: 40, bonusLivello: 30);
    expect(r.videoConfermato(null), 0);
    expect(
        r.videoConfermato((partita: 0, daily: 0, livello: 30, dettaglio: null)),
        0);
    expect(
        r.videoConfermato(
            (partita: 5, daily: 40, livello: 30, dettaglio: null)),
        45);
    expect(
        r.videoConfermato((
          partita: 15,
          daily: 40,
          livello: 0,
          dettaglio: (
            monete: 15,
            xp: 0,
            livello: null,
            accantonate: 0,
            recuperate: 15,
            daRecuperare: 0
          )
        )),
        40);
  });
}
