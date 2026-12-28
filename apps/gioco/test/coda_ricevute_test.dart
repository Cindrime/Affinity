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

const _coda = 'affinity-coda-economia-v1';
http.Response _ok(int monete, int saldo, {bool duplicato = false}) =>
    http.Response(
        jsonEncode({
          'ok': true,
          'monete': monete,
          'duplicato': duplicato,
          'saldo': {'monete': saldo}
        }),
        200);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences p;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    p = await SharedPreferences.getInstance();
    await DatiAccount.allinea(p, 'A');
  });

  Account creaAccount() {
    final a = Account(p, Server(base: 'https://prova.invalid'), Progressi(p))
      ..token = 'uno'
      ..codice = 'A'
      ..economiaAttiva = true;
    a.progressi.dopoSalvataggio = null;
    return a;
  }

  test('Tre ricevute concorrenti, un solo invio alla volta e saldo più recente',
      () async {
    final entrata = Completer<void>();
    final prima = Completer<http.Response>();
    final rotte = <String>[];
    await http.runWithClient(() async {
      final a = creaAccount();
      final daily = a.movimento('daily-bonus', 40);
      final livello = a.movimento('livello', 5, rif: '2');
      final partita = a.partitaEsito({'partita': 'abcdef'});
      final pulizia = a.svuotaCodaEconomia();
      await entrata.future;
      expect(rotte, ['daily-bonus']);
      expect(p.getStringList(_coda), hasLength(3));
      prima.complete(_ok(40, 160));
      expect(await Future.wait([daily, livello, partita]), [40, 5, 28]);
      await pulizia;
      expect(rotte, ['daily-bonus', 'livello', 'abcdef']);
      expect(a.progressi.monete, 193);
      expect(p.getStringList(_coda), isEmpty);
      expect(await a.partitaEsito({'partita': 'zero'}), 0);
      expect(await a.partitaEsito({'partita': 'duplicata'}), isNull);
    },
        () => MockClient((r) async {
              final d = jsonDecode(r.body);
              rotte.add(d['voce'] ?? d['partita']);
              if (rotte.length == 1) {
                entrata.complete();
                return prima.future;
              }
              if (rotte.length == 2) return _ok(5, 165);
              if (rotte.length == 3) return _ok(28, 193);
              return _ok(0, 193, duplicato: rotte.length > 4);
            }));
  });

  test(
      'Offline, 503 e ripristino concorrente conservano le chiavi e la nuova ricevuta',
      () async {
    final entrata = Completer<void>();
    final ripresa = Completer<http.Response>();
    final chiavi = <String>[];
    await http.runWithClient(() async {
      final a = creaAccount();
      expect(
          await Future.wait(
              [a.movimento('daily-bonus', 40), a.movimento('livello', 5)]),
          [null, null]);
      final originali = p.getStringList(_coda)!;
      expect(originali, hasLength(2));
      await a.svuotaCodaEconomia();
      expect(p.getStringList(_coda), originali);
      final invii =
          Future.wait([a.svuotaCodaEconomia(), a.svuotaCodaEconomia()]);
      await entrata.future;
      final nuovo = a.movimento('video-daily', 11);
      ripresa.complete(_ok(40, 160, duplicato: true));
      await invii;
      expect(await nuovo, 11);
      expect(chiavi, hasLength(5));
      expect(chiavi.take(3).toSet(), {chiavi.first});
      expect(chiavi.toSet(), hasLength(3));
      expect(p.getStringList(_coda), isEmpty);
      expect(a.progressi.monete, 176);
    },
        () => MockClient((r) async {
              chiavi.add(jsonDecode(r.body)['chiave']);
              if (chiavi.length == 1) throw http.ClientException('offline');
              if (chiavi.length == 2) return http.Response('{}', 503);
              if (chiavi.length == 3) {
                entrata.complete();
                return ripresa.future;
              }
              return chiavi.length == 4 ? _ok(5, 165) : _ok(11, 176);
            }));
  });

  test(
      'Una risposta tardiva non blocca un altro account e non cancella la vecchia coda',
      () async {
    final entrata = Completer<void>();
    final prima = Completer<http.Response>();
    final sessioni = <String>[];
    await http.runWithClient(() async {
      final a = creaAccount();
      final vecchi = Future.wait(
          [a.movimento('daily-bonus', 40), a.movimento('livello', 5)]);
      await entrata.future;
      await DatiAccount.passaA(p, 'B');
      a
        ..codice = 'B'
        ..token = 'due';
      expect(await a.movimento('video-daily', 11), 11);
      prima.complete(_ok(40, 160));
      expect(await vecchi, [null, null]);
      expect(a.progressi.monete, 21);
      expect(sessioni, ['Bearer uno', 'Bearer due']);
      expect(p.getStringList(_coda), isEmpty);
      await DatiAccount.passaA(p, 'A');
      expect(p.getStringList(_coda), hasLength(2));
    },
        () => MockClient((r) async {
              sessioni.add(r.headers['authorization']!);
              if (sessioni.length == 1) {
                entrata.complete();
                return prima.future;
              }
              return _ok(11, 21);
            }));
  });

  test(
      'Scadenza in volo archivia prima del ritorno a ospite, senza attesa circolare',
      () async {
    var invii = 0;
    await http.runWithClient(() async {
      final a = creaAccount();
      expect(
          await Future.wait(
              [a.movimento('daily-bonus', 40), a.movimento('livello', 5)]),
          [null, null]);
      expect(a.token, isNull);
      expect(p.getStringList(_coda), isNull);
      expect(await a.movimento('video-daily', 11), isNull);
      expect(invii, 1);
      await DatiAccount.passaA(p, 'A');
      expect(p.getStringList(_coda), hasLength(2));
    },
        () => MockClient((r) async {
              invii++;
              return http.Response(
                  '{"errore":"Sessione scaduta: accedi di nuovo."}', 401);
            }));
  });

  test(
      'Coda piena, dati corrotti, altra identità e righe legacy non fermano gli invii validi',
      () async {
    final rotte = <String>[];
    final coda = [
      '{',
      '{"r":"elimina-account","d":{}}',
      '{"profilo":"B","r":"partita-esito","d":{"partita":"B"}}',
      for (var i = 0; i < 197; i++)
        jsonEncode({
          'r': 'partita-esito',
          'd': {'partita': 'A-$i'}
        })
    ];
    await p.setStringList(_coda, coda);
    await http.runWithClient(() async {
      final a = creaAccount();
      expect(await a.partitaEsito({'partita': 'ultima'}), 11);
      expect(rotte, [for (var i = 0; i < 197; i++) 'A-$i', 'ultima']);
      expect(p.getStringList(_coda), isEmpty);
    },
        () => MockClient((r) async {
              rotte.add(jsonDecode(r.body)['partita'] ?? 'rotta errata');
              return _ok(11, 21);
            }));
  });
}
