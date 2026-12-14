import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('La Home e un’apertura immediata condividono il Daily in corso', (t) async {
    var richieste = 0;
    final risposta = Completer<http.Response>();
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (req.url.path != '/api/daily') return http.Response('{}', 503);
      richieste++;
      return risposta.future;
    }));
    final primo = g.dailyDiOggi();
    final secondo = g.dailyDiOggi();
    await t.pump();
    risposta.complete(http.Response('{}', 503));
    final esiti = await Future.wait([primo, secondo]);
    expect(esiti.first.id, esiti.last.id);
    expect(richieste, 1);
    await g.dailyDiOggi();
    expect(richieste, 2);
    await t.pump(const Duration(seconds: 7));
  });
}
