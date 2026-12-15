import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'ripasso_partita_a_test.dart' show apriPartita;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Rivela chiarisce la perdita dei punti in $lingua', (t) async {
      await apriPartita(t, lingua);
      t.view.physicalSize = const Size(320, 568);
      await t.pump();
      final rivela = find.text(tr('Rivela'));
      await t.ensureVisible(rivela);
      await t.pump();
      await t.tap(rivela);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text(tr('Rivelare la parola?')), findsOneWidget);
      expect(find.text(tr('La parola verrà rivelata e la partita non darà punti.')), findsOneWidget);
      await t.tap(find.text(tr('Annulla')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(Tastiera), findsOneWidget);
      expect(rivela, findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
