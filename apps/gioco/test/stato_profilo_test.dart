import 'dart:convert';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:aehtra_core/aehtra_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
      'Lettura localizzata, salvataggio del solo id, profilo pubblico e rimozione',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    String? stato;
    final server = Server(
        base: 'https://example.org',
        client: MockClient((r) async {
          if (r.url.path == '/api/acc/stati-profilo') {
            expect(r.method, 'GET');
            return http.Response.bytes(
                utf8.encode(
                    '{"frasi":{"a":{"it":"x","pt-BR":"ç"},"b":{"en":"y"}}}'),
                200);
          }
          if (r.url.path == '/api/acc/profilo-pubblico')
            return http.Response(jsonEncode({'statoId': stato}), 200);
          expect(r.url.path, '/api/acc/profilo');
          expect(r.method, 'POST');
          final dati = jsonDecode(r.body) as Map;
          expect(dati.keys, unorderedEquals(['lingua', 'statoId']));
          stato = dati['statoId'];
          return http.Response(
              jsonEncode({
                'profilo': {if (stato != null) 'statoId': stato}
              }),
              200);
        }));
    final a = Account(prefs, server, Progressi(prefs))..token = 'prova';
    expect(await frasiProfilo(a.acc, 'it'), {'a': 'x'});
    expect(await impostaStato(a.acc, 'a'), isTrue);
    final (p, _) = await a.acc('profilo-pubblico', {'nick': 'test'});
    expect((await frasiProfilo(a.acc, 'pt'))[p!['statoId']], 'ç');
    expect(await impostaStato(a.acc, null), isTrue);
    expect(stato, isNull);
  });
  test('Spento, errore o conferma incoerente', () async {
    for (final j in <Map<String, dynamic>>[
      {'frasi': {}},
      {
        'attivo': false,
        'frasi': {'a': 'x'}
      },
      {'errore': 'x'},
      {
        'profilo': {'statoId': 'b'}
      }
    ]) {
      expect(await frasiProfilo((_, __) async => (j, null), 'it'), isEmpty);
      expect(await impostaStato((_, __) async => (j, null), 'a'), isFalse);
    }
    expect(await frasiProfilo((_, __) async => (null, 'errore'), 'it'), isEmpty);
  });
}
