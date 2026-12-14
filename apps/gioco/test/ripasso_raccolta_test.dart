import 'package:affinity/schermate/raccolta.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('raccolta offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataRaccolta(gioco: g),
          (req) async => http.Response('{}', 503));
      for (final nome in ['Per tema', 'Parole', 'Le tue stelle']) {
        final scheda = find.text(tr(nome)).last;
        await t.tap(scheda);
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        expect(scheda.hitTestable(), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
