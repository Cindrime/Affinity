import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets(
      'Ponte mostra entrambe le parole e due tocchi chiudono una sola manche',
      (t) async {
    await apriVista(t, 'it', (g) => SchermataPonte(gioco: g),
        (_) async => http.Response('{}', 503));
    final coppia = t
        .widgetList<ParoleIntere>(find.byType(ParoleIntere))
        .map((p) => p.testo.toLowerCase())
        .toSet();
    expect(coppia.length, greaterThanOrEqualTo(2));
    final prova =
        ['mare', 'sole', 'casa'].firstWhere((p) => !coppia.contains(p));
    final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
    for (final c in prova.split('')) {
      tastiera.onLettera(c);
    }
    tastiera.onInvio();
    await t.pump();
    final fine = find.text('Mi basta questo ponte');
    await t.tap(fine);
    await t.tap(fine);
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    expect(find.textContaining('Ponte 1 di 5'), findsOneWidget);
    expect(find.text('Tu'), findsOneWidget);
    expect(find.text(prova), findsWidgets);
    expect(find.byType(Tastiera), findsNothing);
    final avanti = find.text('Avanti');
    await t.tap(avanti);
    await t.tap(avanti);
    await t.pump();
    expect(find.textContaining('Ponte 2 di 5'), findsOneWidget);
    expect(find.byType(Tastiera), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
