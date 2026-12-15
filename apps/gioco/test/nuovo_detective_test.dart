import 'dart:async';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Detective distingue attesa, errore iniziale e catalogo vuoto', (t) async {
    final prima = Completer<http.Response>();
    var n = 0;
    await apriVista(t, 'de', (g) => SchermataDetective(gioco: g), (req) async {
      if (req.url.path != '/api/casi') return http.Response('{}', 404);
      if (++n == 1) return prima.future;
      return http.Response('{"casi":[]}', 200);
    });
    expect(find.text(tr('Caricamento…')), findsOneWidget);
    prima.complete(http.Response('{}', 503));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final errore = find.text(tr('Errore del server.'));
    final vuoto = find.text(tr('Nessun caso disponibile.'));
    expect(errore, findsOneWidget);
    expect(vuoto, findsNothing);
    final riprova = find.text(tr('Riprova'));
    await t.ensureVisible(riprova);
    await t.pump();
    await t.tap(riprova);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(n, 2);
    expect(errore, findsNothing);
    expect(vuoto, findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
