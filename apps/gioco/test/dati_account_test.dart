// Due account sullo stesso telefono (bug build 682, 13/12/2026): entrando con un altro account la Posta
// mostrava «La tua settimana» dell'account admin. Ora Posta, riepilogo, regali ritirati, code senza rete,
// club, casi Detective e progressi sono separati per account; l'ospite che si registra non perde nulla.
import 'dart:convert';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/dati_account.dart';
import 'package:affinity/servizi/posta.dart';
import 'package:aehtra_core/aehtra_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Server finto: due account (admin e un altro), ognuno con il suo salvataggio.
class _ServerFinto {
  final salvati = <String, Map<String, dynamic>>{
    'AFF-ADM': {'punti': 500, 'monete': 900, 'aggiornato': 1000},
    'AFF-ALT': {'punti': 20, 'monete': 50, 'aggiornato': 1000},
  };
  final nick = {'AFF-ADM': 'andrei', 'AFF-ALT': 'secondo'};
  bool sessioneScaduta = false;
  Map<String, dynamic>? economia;
  String? dentro;

  Map<String, dynamic> _profilo(String c) => {'nick': nick[c], 'codice': c, 'email': '${nick[c]}@esempio.it', 'admin': c == 'AFF-ADM'};
  Map<String, dynamic> _salvataggio(String c) => {'quando': '2026-12-13T10:00:00Z', 'dati': {'nativa': salvati[c]}};

  http.Client get client => MockClient((r) async {
        final rotta = r.url.path.replaceFirst('/api/acc/', '');
        final dati = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
        final codice = (r.headers['authorization'] ?? '').replaceFirst('Bearer tok-', '');
        Map<String, dynamic> j;
        switch (rotta) {
          case 'entra':
            final c = dati['chi'] == 'andrei' ? 'AFF-ADM' : 'AFF-ALT';
            dentro = c;
            j = {'token': 'tok-$c', 'profilo': _profilo(c), 'salvataggio': _salvataggio(c)};
          case 'registra':
            nick['AFF-NEW'] = dati['nick'] as String;
            j = {'token': 'tok-AFF-NEW', 'profilo': _profilo('AFF-NEW')};
          case 'salva':
            salvati[codice] = Map<String, dynamic>.from((dati['dati'] as Map)['nativa'] as Map);
            j = {'ok': true};
          case 'io':
            j = sessioneScaduta
                ? {'errore': 'Sessione scaduta: accedi di nuovo.'}
                : {'profilo': _profilo(codice), 'salvataggio': _salvataggio(codice), if (economia != null) 'economia': economia};
          default:
            j = sessioneScaduta ? {'errore': 'Sessione scaduta: accedi di nuovo.'} : {'ok': true};
        }
        return http.Response(jsonEncode(j), j['errore'] != null ? 401 : 200, headers: {'content-type': 'application/json; charset=utf-8'});
      });
}

Future<void> _lettera(SharedPreferences p, String id, {String tipo = 'settimana'}) =>
    Posta.aggiungi(p, Lettera(id: id, tipo: tipo, titolo: 'La tua settimana', testo: '14 partite in 2 giorni'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Esci da admin ed entra con un altro account: niente Posta, riepilogo, regali, code né progressi dell\'admin', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final s = _ServerFinto();
    await http.runWithClient(() async {
      final a = Account(p, Server(base: 'https://prova.invalid'), Progressi(p));
      await DatiAccount.allinea(p, '');
      expect(await a.entra(chi: 'andrei', password: 'x'), isNull);
      expect(a.progressi.punti, 500);
      // l'admin gioca: lettera della settimana, regali ritirati, un movimento rimasto in coda, club, casi letti
      await _lettera(p, 'settimana-2026-12-07');
      await p.setString('affinity-riepilogo', '2026-12-07');
      await p.setStringList('affinity-regali-ritirati', ['regalo-tutti-1']);
      await p.setStringList('affinity-coda-economia-v1', ['{"r":"movimento","d":{"voce":"x","monete":5}}']);
      await p.setString('affinity-club', '{"nome":"Club admin"}');
      await p.setStringList('detective_casi_giocati', ['caso-1']);

      await a.esci();
      expect(Posta.tutte(p), isEmpty);
      expect(a.progressi.punti, 0);

      expect(await a.entra(chi: 'secondo', password: 'x'), isNull);
      expect(a.nick, 'secondo');
      expect(Posta.tutte(p), isEmpty, reason: 'la Posta dell\'admin non deve comparire');
      expect(p.getString('affinity-riepilogo'), isNull, reason: 'il riepilogo si rifà con le partite di questo account');
      expect(p.getStringList('affinity-regali-ritirati'), isNull, reason: 'un regalo per tutti va dato anche a questo account');
      expect(p.getStringList('affinity-coda-economia-v1'), isNull, reason: 'i movimenti dell\'admin non partono col token di un altro');
      expect(p.getString('affinity-club'), isNull);
      expect(p.getStringList('detective_casi_giocati'), isNull);
      expect(a.progressi.punti, 20);
      expect(a.progressi.monete, 50);

      // l'altro account riceve la sua lettera, poi esce; l'admin rientra e ritrova tutto il suo
      await _lettera(p, 'settimana-altro');
      await a.esci();
      expect(await a.entra(chi: 'andrei', password: 'x'), isNull);
      expect(Posta.tutte(p).map((x) => x.id), ['settimana-2026-12-07']);
      expect(p.getString('affinity-riepilogo'), '2026-12-07');
      expect(p.getStringList('affinity-regali-ritirati'), ['regalo-tutti-1']);
      expect(p.getStringList('affinity-coda-economia-v1'), hasLength(1));
      expect(p.getString('affinity-club'), contains('Club admin'));
      expect(a.progressi.punti, 500);

      // e il secondo ritrova la sua lettera, non quella dell'admin
      await a.esci();
      expect(await a.entra(chi: 'secondo', password: 'x'), isNull);
      expect(Posta.tutte(p).map((x) => x.id), ['settimana-altro']);
    }, () => s.client);
  });

  test('Sessione scaduta: i dati dell\'account non restano all\'ospite né passano a un account nuovo', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final s = _ServerFinto();
    await http.runWithClient(() async {
      final a = Account(p, Server(base: 'https://prova.invalid'), Progressi(p));
      await DatiAccount.allinea(p, '');
      await a.entra(chi: 'andrei', password: 'x');
      await _lettera(p, 'settimana-admin');
      s.sessioneScaduta = true;
      await a.aggiorna();
      expect(a.registrato, isFalse);
      expect(Posta.tutte(p), isEmpty);
      expect(a.progressi.punti, 0, reason: 'l\'ospite non eredita i progressi dell\'admin');

      expect(await a.registra(email: 'nuovo@esempio.it', password: 'password1', nick: 'nuovo'), isNull);
      expect(s.salvati['AFF-NEW']!['punti'], 0, reason: 'il nuovo account non riceve i progressi dell\'admin');
      expect(Posta.tutte(p), isEmpty);
    }, () => s.client);
  });

  test('Sessione scaduta a gioco aperto (Ruota, build 685): il telefono torna ospite e il saldo del server non resta acceso', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final s = _ServerFinto()..economia = {'monete': 436, 'xp': 500, 'rating': 1000};
    await http.runWithClient(() async {
      final a = Account(p, Server(base: 'https://prova.invalid'), Progressi(p));
      await DatiAccount.allinea(p, '');
      await a.entra(chi: 'andrei', password: 'x');
      await a.aggiorna();
      expect(a.economiaAttiva, isTrue);
      expect(a.progressi.monete, 436);
      // il server non riconosce più l'accesso mentre la Home è aperta
      s.sessioneScaduta = true;
      final (j, e) = await a.acc('ruota-gira', {'gratis': true, 'chiave': 'k1'});
      expect(j, isNull);
      expect(e, 'Sessione scaduta: accedi di nuovo.');
      expect(a.registrato, isFalse, reason: 'non resta un account a metà che manda chiamate senza accesso valido');
      expect(a.economiaAttiva, isFalse, reason: 'da ospite Ruota, Forziere e partite usano il telefono');
      expect(a.progressi.monete, isNot(436), reason: 'l\'ospite non tiene il saldo dell\'account');
    }, () => s.client);
  });

  test('Esci: il saldo del server si spegne con l\'account', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final s = _ServerFinto()..economia = {'monete': 436};
    await http.runWithClient(() async {
      final a = Account(p, Server(base: 'https://prova.invalid'), Progressi(p));
      await DatiAccount.allinea(p, '');
      await a.entra(chi: 'andrei', password: 'x');
      await a.aggiorna();
      expect(a.economiaAttiva, isTrue);
      await a.esci();
      expect(a.registrato, isFalse);
      expect(a.economiaAttiva, isFalse);
    }, () => s.client);
  });

  test('L\'ospite che si registra tiene Posta e progressi (migrazione ospite → account)', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final s = _ServerFinto();
    await http.runWithClient(() async {
      final a = Account(p, Server(base: 'https://prova.invalid'), Progressi(p));
      await DatiAccount.allinea(p, '');
      a.progressi.punti = 30;
      await a.progressi.salva();
      await _lettera(p, 'benvenuto', tipo: 'avviso');
      expect(await a.registra(email: 'nuovo@esempio.it', password: 'password1', nick: 'nuovo'), isNull);
      expect(a.progressi.punti, 30);
      expect(s.salvati['AFF-NEW']!['punti'], 30);
      expect(Posta.tutte(p).map((x) => x.id), ['benvenuto']);
      expect(DatiAccount.proprietario(p), 'AFF-NEW');
    }, () => s.client);
  });

  test('Prima apertura con la correzione: via i riepiloghi della settimana che potevano essere di un altro account', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    await _lettera(p, 'settimana-2026-12-07');
    await _lettera(p, 'regalo-1', tipo: 'regalo');
    await p.setString('affinity-riepilogo', '2026-12-07');
    await DatiAccount.allinea(p, 'AFF-ALT');
    expect(Posta.tutte(p).map((x) => x.id), ['regalo-1']);
    expect(p.getString('affinity-riepilogo'), isNull);
    expect(DatiAccount.proprietario(p), 'AFF-ALT');
    // la seconda volta non tocca più niente
    await _lettera(p, 'settimana-2026-12-14');
    await DatiAccount.allinea(p, 'AFF-ALT');
    expect(Posta.tutte(p), hasLength(2));
  });
}
