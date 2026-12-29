import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final cambia in [false, true]) {
    testWidgets('Due tocchi con addebito in viaggio, cambio profilo $cambia',
        (t) async {
      late final Completer<void> richiesta;
      late final Completer<http.Response> risposta;
      var invii = 0;
      final server = MockClient((req) async {
        if (req.url.path.endsWith('/movimento')) {
          invii++;
          if (!richiesta.isCompleted) richiesta.complete();
          return risposta.future;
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
            richiesta = Completer<void>();
            risposta = Completer<http.Response>();
            final prima = g.progressi.spendi(30);
            await richiesta.future.timeout(const Duration(seconds: 3));
            final seconda = g.progressi.spendi(30);
            if (cambia) {
              g.account
                ..token = 'due'
                ..codice = 'B';
              g.progressi.monete = 78;
            }
            risposta.complete(http.Response(
                '{"ok":true,"monete":-30,"saldo":{"monete":90,"xp":0}}', 200));
            expect(await prima, !cambia);
            expect(await seconda, isFalse);
            expect(invii, 1);
            expect(g.progressi.monete, cambia ? 78 : 90);
          }, () => server));
    });
  }
  for (final codice in [200, 402, 409, 503]) {
    testWidgets('Acquisto con 30 monete e risposta $codice', (t) async {
      final chiavi = <String>[];
      var ripresa = false;
      final server = MockClient((req) async {
        if (req.url.path.endsWith('/movimento')) {
          chiavi.add(jsonDecode(req.body)['chiave']);
          if (!ripresa) {
            if (codice == 402)
              return http.Response(
                  '{"errore":"Monete insufficienti.","saldo":12}', 402);
            if (codice == 409)
              return http.Response('{"errore":"Prezzo non aggiornato."}', 409);
            if (codice == 503) return http.Response('', 503);
          }
          return http.Response(
              '{"ok":true,"monete":-30,"saldo":{"monete":90,"xp":0}}', 200);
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
            final ok = await g.progressi.spendi(30, 'varie');
            await g.account.svuotaCodaEconomia();
            expect(ok, codice == 200 || codice == 503);
            expect(g.progressi.monete,
                switch (codice) { 402 => 12, 409 => 120, _ => 90 });
            ripresa = true;
            await g.account.svuotaCodaEconomia();
            expect(chiavi.toSet(), hasLength(1));
            expect(chiavi.length, codice == 503 ? 3 : 1);
            expect(g.progressi.monete,
                switch (codice) { 402 => 12, 409 => 120, _ => 90 });
            expect(g.prefs.getStringList('affinity-coda-economia-v1'), isEmpty);
          }, () => server));
    });
  }
}
