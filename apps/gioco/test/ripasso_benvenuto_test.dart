import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('benvenuto offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataBenvenuto(gioco: g),
          (req) async => http.Response('{}', 503));
      final scelta = find.text(tr(lingua == 'de' ? 'Crea account' : 'Ho già un account')).last;
      await t.ensureVisible(scelta);
      await t.pump();
      await t.tap(scelta);
      await t.pump(const Duration(milliseconds: 350));
      final campo = find.byType(EditableText).first;
      await t.ensureVisible(campo);
      await t.showKeyboard(campo);
      t.view.viewInsets = const FakeViewPadding(bottom: 180);
      await t.pumpAndSettle();
      expect(campo, findsOneWidget);
      t.view.resetViewInsets();
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
