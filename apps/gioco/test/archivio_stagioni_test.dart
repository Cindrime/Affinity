import 'dart:convert';
import 'package:affinity/schermate/stagione.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final numero in [0, 1, 4]) {
    testWidgets('Archivio con $numero mesi e recupero dopo errore', (t) async {
      final richieste = <int>[];
      final g = await preparaGioco(t, server: MockClient((req) async {
        if (req.url.path != '/api/stagioni') return http.Response('{}', 200);
        final pagina = int.parse(req.url.queryParameters['pagina']!);
        richieste.add(pagina);
        if (richieste.length == 1) return http.Response('', 503);
        return http.Response(jsonEncode({
          'totale': numero,
          'stagioni': [
            for (var i = (pagina - 1) * 3; i < numero && i < pagina * 3; i++)
              {'mese': '2026-0${i + 1}', 'primi': [{'pos': 1, 'nick': 'test$i', 'punti': 10}]},
          ],
        }), 200);
      }));
      await t.pumpWidget(MaterialApp(home: SchermataArchivio(gioco: g)));
      await t.pump();
      await t.tap(find.text(tr('Riprova')));
      await t.pump();
      expect(richieste, [1, 1]);
      if (numero == 0) {
        expect(find.text(tr('A fine stagione ritroverai qui la tua medaglia e tutti i capitoli della storia.')), findsOneWidget);
      } else {
        if (numero == 4) {
          await t.tap(find.text(tr('Avanti')));
          await t.pump();
          expect(richieste, [1, 1, 2]);
          expect(find.textContaining('2026-04'), findsOneWidget);
        }
        await t.tap(find.textContaining('2026-01'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        expect(find.textContaining('@test0'), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    });
  }
}
