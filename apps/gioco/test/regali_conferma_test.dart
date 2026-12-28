import 'dart:async';
import 'dart:convert';
import 'package:aehtra_core/aehtra_core.dart';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/dati_account.dart';
import 'package:affinity/servizi/posta.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const vecchiaChiave = 'affinity-regali-ritirati';
const premi = [
  {
    'id': 'uno',
    'monete': 40,
    'gettoni': 2,
    'scudi': 1,
    'punti': 15,
    'oggetto': 'astro'
  },
  {'id': 'uno', 'monete': 40, 'gettoni': 2},
  {'id': 'due', 'monete': 30, 'accreditato': true},
  {'id': 'tre', 'messaggio': 'Buona sera'},
  {'id': 'guasto', 'monete': 'illeggibile'},
];

http.Response risposta(Object j, [int stato = 200]) =>
    http.Response(jsonEncode(j), stato);
Lettera lettera(Regalo r) => Lettera(
    id: 'regalo-${r.id}',
    titolo: 'Messaggio',
    tipo: 'avviso',
    testo: r.messaggio);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences p;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    p = await SharedPreferences.getInstance();
    await DatiAccount.allinea(p, 'A');
  });

  Account entra() {
    final a = Account(p, Server(base: 'https://test.invalid'), Progressi(p))
      ..token = 'uno'
      ..codice = 'A';
    a.progressi.dopoSalvataggio = null;
    return a;
  }

  for (final rotta in ['regali', 'economia-avvia']) {
    test('Cambio profilo prima della risposta a $rotta', () async {
      final avvio = Completer<void>();
      final rispostaTardiva = Completer<http.Response>();
      final richieste = <String>[];
      await http.runWithClient(() async {
        final a = entra();
        final pending = rotta == 'regali'
            ? a.ritiraRegali(lettera: lettera)
            : a.avviaEconomia();
        await avvio.future;
        a
          ..token = 'due'
          ..codice = 'B';
        await DatiAccount.passaA(p, 'B');
        a.progressi.applica({'monete': 101});
        rispostaTardiva.complete(risposta({
          'regali': premi,
          'attivo': true,
          'saldo': {'monete': 999}
        }));
        await pending;
        expect(a.progressi.monete, 101);
        expect(a.economiaAttiva, isFalse);
        expect(a.progressi.regaliRitirati, isEmpty);
        expect(a.progressi.gettoni, 0);
        expect(p.getStringList(vecchiaChiave), isNull);
        expect(Posta.tutte(p), isEmpty);
        expect(richieste, [rotta]);
      },
          () => MockClient((r) async {
                richieste.add(r.url.pathSegments.last);
                if (!avvio.isCompleted) avvio.complete();
                return rispostaTardiva.future;
              }));
    });
  }

  test(
      'Salvataggio rifiutato, riavvio e conferma ripetuta senza doppi accrediti',
      () async {
    var salvo = false;
    final richieste = <String>[];
    Map? copiato;
    List? confermati;
    await http.runWithClient(() async {
      final a = entra();
      a.progressi.monete = 100;
      final nuovi = await a.ritiraRegali(lettera: lettera);
      expect(nuovi.map((r) => r.id), ['uno', 'due', 'tre']);
      expect(richieste, ['regali', 'salva']);
      expect(Posta.tutte(p).single.testo, 'Buona sera');
      // Riparte dal solo JSON nativo come dopo una chiusura fra le due scritture.
      await p.remove(vecchiaChiave);
      salvo = true;
      final b = entra();
      for (var i = 0; i < 2; i++) {
        expect(await b.ritiraRegali(lettera: lettera), isEmpty);
        expect(b.progressi.monete, 140);
        expect(b.progressi.gettoni, 2);
        expect(b.progressi.scudi, 1);
        expect(b.progressi.punti, 15);
        expect(b.progressi.posseduti, contains('astro'));
        expect(Posta.tutte(p), hasLength(1));
      }
      expect(copiato?['regaliRitirati'], ['uno', 'due', 'tre']);
      expect(copiato?['monete'], 140);
      expect(confermati, ['uno', 'due', 'tre']);
      expect(richieste, [
        'regali',
        'salva',
        'regali',
        'salva',
        'regali-ok',
        'regali',
        'salva',
        'regali-ok'
      ]);
    },
        () => MockClient((r) async {
              final rotta = r.url.pathSegments.last;
              richieste.add(rotta);
              if (rotta == 'regali') return risposta({'regali': premi});
              if (rotta == 'salva') {
                copiato = jsonDecode(r.body)['dati']['nativa'];
                if (!salvo) return risposta({'errore': 'Riprova'}, 503);
              }
              if (rotta == 'regali-ok') confermati = jsonDecode(r.body)['ids'];
              return risposta({'ok': true});
            }));
  });

  test('Conferma interrotta da una sessione scaduta, il premio appartiene ad A',
      () async {
    final sospesa = Completer<void>(), via = Completer<void>();
    final richieste = <String>[];
    await http.runWithClient(() async {
      final a = entra();
      final primo = a.ritiraRegali(lettera: lettera);
      await sospesa.future;
      expect(Progressi(p).gettoni, 2);
      expect(Progressi(p).regaliRitirati, contains('uno'));
      expect(Posta.tutte(p).single.testo, 'Buona sera');
      expect(await a.ritiraRegali(lettera: lettera), isEmpty);
      via.complete();
      expect(await primo, isEmpty);
      expect(a.registrato, isFalse);
      expect(a.progressi.gettoni, 0);
      expect(a.progressi.regaliRitirati, isEmpty);
      expect(Posta.tutte(p), isEmpty);
      final archiviato = await DatiAccount.passaA(p, 'A');
      expect(archiviato?['gettoni'], 2);
      expect(archiviato?['regaliRitirati'], contains('uno'));
      expect(Posta.tutte(p).single.testo, 'Buona sera');
      expect(richieste, ['regali', 'salva', 'regali-ok']);
    },
        () => MockClient((r) async {
              final rotta = r.url.pathSegments.last;
              richieste.add(rotta);
              if (rotta == 'regali') return risposta({'regali': premi});
              if (rotta == 'regali-ok') {
                sospesa.complete();
                await via.future;
                return risposta({'errore': 'Sessione scaduta'}, 401);
              }
              return risposta({'ok': true});
            }));
  });

  test('L’ospite non apre alcun ritiro e le vecchie ricevute restano valide',
      () async {
    var richieste = 0;
    await http.runWithClient(() async {
      final a = entra()..token = null;
      await a.avviaEconomia();
      expect(await a.ritiraRegali(), isEmpty);
      expect(richieste, 0);
      await p.setStringList(vecchiaChiave, ['uno']);
      a.token = 'uno';
      expect(await a.ritiraRegali(), isEmpty);
      expect(a.progressi.gettoni, 0);
      expect(Progressi(p).regaliRitirati, contains('uno'));
    },
        () => MockClient((r) async {
              richieste++;
              if (r.url.path.endsWith('/regali'))
                return risposta({
                  'regali': [premi.first]
                });
              return risposta({'ok': true});
            }));
  });
}
