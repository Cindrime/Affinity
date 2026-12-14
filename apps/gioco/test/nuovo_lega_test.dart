import 'package:affinity/schermate/lega.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/avatar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final presenti in [false, true]) {
    testWidgets('Premi di lega dal server, presenti $presenti', (t) async {
      await apriVista(t, presenti ? 'fr' : 'de', (g) => SchermataLega(gioco: g),
          (_) async => http.Response(presenti ? '{"premi":[93,47]}' : '{}', 200),
          registrato: true);
      expect(find.text(tr('Premi')), presenti ? findsOneWidget : findsNothing);
      final monete = find.descendant(of: find.byType(SchermataLega), matching: find.byType(Monete));
      expect(t.widgetList<Monete>(monete).map((m) => m.quante), presenti ? [93, 47] : <int>[]);
      expect(find.text(tr('Gioca una partita per entrare in una lega')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
