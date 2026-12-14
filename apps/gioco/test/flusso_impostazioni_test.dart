import 'dart:convert';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Lingua in tempo reale e preferenze per tipo di notifica', (t) async {
    final valori = {'daily': true, 'tornei': false, 'amici': true};
    final invii = <Map>[];
    final apri = ValueNotifier(false);
    addTearDown(apri.dispose);
    await apriVista(t, 'fr', (g) => ValueListenableBuilder<bool>(
        valueListenable: apri,
        builder: (_, attiva, child) => attiva
            ? SchermataImpostazioni(gioco: g) : const SizedBox()),
        (req) async {
      if (!req.url.path.endsWith('/preferenze-notifiche')) {
        return http.Response('{}', 200);
      }
      if (req.method == 'POST') {
        final dati = jsonDecode(req.body) as Map;
        invii.add(dati);
        for (final tipo in valori.keys.toList()) {
          if (dati[tipo] is bool) valori[tipo] = dati[tipo];
        }
      }
      return http.Response(jsonEncode(valori), 200);
    }, registrato: true);
    t.view.physicalSize = const Size(820, 1180);
    apri.value = true;
    await t.pumpAndSettle();
    final titolo = tr('Impostazioni');
    expect(find.text(titolo), findsOneWidget);
    await t.tap(find.text(tr('Lingua')));
    await t.pumpAndSettle();
    await t.tap(find.text(Lingua.nomi['it']!));
    await t.pumpAndSettle();
    expect(Lingua.codice.value, 'it');
    expect(find.text('Impostazioni'), findsOneWidget);
    expect(find.text(titolo), findsNothing);
    final lista = find.descendant(of: find.byType(ListView).first,
        matching: find.byType(Scrollable)).first;
    await t.scrollUntilVisible(find.text('Notifiche'), 200, scrollable: lista);
    await t.pumpAndSettle();
    for (final nome in ['Tornei', 'Daily']) {
      await t.ensureVisible(find.text(nome));
      await t.pumpAndSettle();
      await t.tap(find.text(nome));
      await t.pumpAndSettle();
    }
    expect(invii, hasLength(2));
    expect(invii.first['tornei'], isTrue);
    expect(invii.last['daily'], isFalse);
    expect(valori, {'daily': false, 'tornei': true, 'amici': true});
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
