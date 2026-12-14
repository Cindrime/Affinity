import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Al contrario, invio vuoto e nuova digitazione in $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataContrario(gioco: g),
          (_) async => http.Response('{}', 503));
      Finder tasto(String s) => find.descendant(of: find.byType(Tastiera), matching: find.text(s));
      await t.tap(tasto(tr('Invia')));
      await t.pump();
      final avviso = find.text(tr('Una parola sola per indizio'));
      expect(avviso, findsOneWidget);
      await t.tap(tasto('a'));
      await t.pump();
      expect(avviso, findsNothing);
      expect(find.text('a'), findsNWidgets(2));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
