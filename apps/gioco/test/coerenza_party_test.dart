import 'package:affinity/schermate/party.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Bomba cambia la parola dopo la rivelazione, premio singolo',
      (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataParty(gioco: g),
        (_) async => http.Response('{}', 503));
    t.view.physicalSize = const Size(430, 932);
    await t.pumpAndSettle();
    Future<void> premi(String testo) async {
      final quale = find.text(testo);
      if (quale.evaluate().isEmpty) {
        await t.scrollUntilVisible(quale, 150,
            scrollable: find.byType(Scrollable).first);
      }
      await t.ensureVisible(quale);
      await t.pumpAndSettle();
      await t.tap(quale);
      await t.pumpAndSettle();
    }

    await premi('Caos');
    await premi('Caos totale');
    await premi('Gran finale');
    await premi('Bomba');
    await premi('Inizia la serata');
    await premi('Via!');
    final parole = <String>{};
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(seconds: 55));
      await t.pumpAndSettle();
      final riga = t.widget<Text>(find.textContaining('La parola era')).data!;
      parole.add(riga.split('La parola era').last);
      if (i < 2) await premi('Nuova bomba');
    }
    expect(parole, hasLength(3));
    await premi('Classifica');
    await premi('Il podio!');
    final fine = find.widgetWithText(PulsanteOro, 'Fine serata (+30 monete)');
    await t.scrollUntilVisible(fine, 130,
        scrollable: find.byType(Scrollable).first);
    final prima = g.progressi.monete;
    final chiudi = t.widget<PulsanteOro>(fine).onTap!;
    chiudi();
    chiudi();
    await t.pumpAndSettle();
    expect(g.progressi.monete, prima + 30);
    expect(fine, findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
