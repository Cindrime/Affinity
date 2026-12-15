import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'ripasso_partita_a_test.dart' show apriPartita;

void main() {
  for (final riduci in [true, false]) {
    testWidgets('Partita compatta, tastiera e avvisi con riduzione $riduci', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: riduci);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await apriPartita(t, 'it');
      t.view.physicalSize = const Size(320, 568);
      t.view.padding = const FakeViewPadding(top: 24, bottom: 16);
      await t.pump();
      final tastiera = find.byType(Tastiera);
      final campo = find.bySemanticsLabel(tr('Parola scritta'));
      final tasti = t.widget<Tastiera>(tastiera);
      expect(tasti.margineBasso, 16);
      expect(find.text(tr('Inserisci una parola…')), findsOneWidget);
      Future<void> verifica() async {
        await t.pump();
        await t.pump();
        await t.pump(riduci ? Duration.zero : const Duration(milliseconds: 250));
        final r = t.getRect(campo);
        expect(r.top, greaterThanOrEqualTo(24));
        expect(r.bottom, lessThanOrEqualTo(t.getTopLeft(tastiera).dy + .5));
      }
      tasti.onLettera('a');
      await verifica();
      tasti.onDettata!('zzzzzzzzzzzzzzzzzzzz');
      await t.pump();
      await verifica();
      expect(t.getSemantics(campo).value, contains('zzzzzz'));
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await verifica();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
