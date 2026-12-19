import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('Il Duello distingue errori HTTP, rete assente e messaggi del gioco',
      (t) async {
    final risposte = [
      http.Response('', 400),
      http.Response('{"dato":"privato"', 502),
      http.Response('{"errore":"Stanza chiusa."}', 404),
    ];
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (req.url.path.endsWith('/ospite')) {
        return http.Response('{"token":"osp","nick":"ospite_1234"}', 200);
      }
      if (!req.url.path.endsWith('/duello-stato')) return http.Response('{}', 200);
      if (risposte.isEmpty) throw http.ClientException('offline');
      return risposte.removeAt(0);
    }));
    Future<String?> stato() async =>
        (await g.account.accOnline('duello-stato', {'codice': '12345'})).$2;
    for (final codice in [400, 502]) {
      expect(await stato(), tr('Errore del server.'));
      expect(Account.ultimoErroreRete, contains('HTTP $codice'));
      expect(Account.ultimoErroreRete, isNot(contains('privato')));
    }
    expect(await stato(), 'Stanza chiusa.');
    expect(await stato(), tr('Nessuna connessione con il server. Riprova tra poco.'));
  });
}
