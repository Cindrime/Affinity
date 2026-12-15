import 'package:affinity/schermate/crediti.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/versione.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Crediti locali $lingua senza rete', (t) async {
      await apriVista(t, lingua, (g) => const SchermataCrediti(),
          (req) async => http.Response('{}', 503));
      expect(find.text(firmaAllusive), findsOneWidget);
      expect(t.getRect(find.text(tr('Crediti e licenze'))).top, greaterThanOrEqualTo(24));
      await t.scrollUntilVisible(find.text(firmaSurrexi), 280);
      expect(find.text(firmaSurrexi), findsOneWidget);
      final licenze = find.text(tr("Licenze dei componenti dell'app"));
      await t.scrollUntilVisible(licenze, 260);
      await t.pumpAndSettle();
      expect(t.getRect(licenze).bottom, lessThanOrEqualTo(552));
      if (lingua == "de") {
        await t.tap(licenze);
        await t.pump();
        await t.pump(const Duration(seconds: 3));
        await t.pump(const Duration(seconds: 1));
        expect(find.byType(SchermataCrediti), findsNothing);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
