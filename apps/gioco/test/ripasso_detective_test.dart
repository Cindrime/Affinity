import 'dart:async';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/copertina_caso.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Detective, Riprova supera la cache vuota anche dopo un 503', (t) async {
    var n = 0;
    final risposta = Completer<http.Response>();
    await apriVista(t, 'de', (g) => SchermataDetective(gioco: g), (req) async {
      if (req.url.path != '/api/casi') return http.Response('{}', 404);
      if (++n == 1) return http.Response('{"casi":[]}', 200);
      if (n == 2) return http.Response('{}', 503);
      return risposta.future;
    });
    final riprova = find.text(tr('Riprova'));
    for (var i = 0; i < 2; i++) {
      await t.ensureVisible(riprova);
      await t.pump();
      await t.tap(riprova);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(n, 3);
    expect(riprova, findsNothing);
    risposta.complete(http.Response('{"casi":[{"id":"caso-1","titolo":"Test","lingua":"de"}]}', 200));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(LibroCaso), findsOneWidget);
    expect(t.getSize(find.byTooltip(tr('Indietro'))).height, greaterThanOrEqualTo(44));
    await t.runAsync(() => Lingua.scegli('fr'));
    t.view.physicalSize = const Size(820, 1180);
    await t.pump();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
