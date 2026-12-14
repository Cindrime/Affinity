import 'package:affinity/schermate/club.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Campi del nuovo club in $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataClub(gioco: g),
          (_) async => http.Response('{}', 200), registrato: true);
      final nome = find.byType(EditableText).first;
      final sigla = find.byType(EditableText).at(1);
      expect(t.getRect(sigla).top, greaterThan(t.getRect(nome).bottom));
      expect(t.getSize(sigla).width, t.getSize(nome).width);
      await t.enterText(nome, 'Test');
      await t.enterText(sigla, 'ABCD');
      await t.pumpAndSettle();
      expect(find.text(tr('Nome del club')), findsOneWidget);
      expect(find.text(tr('Sigla facoltativa (max 4)')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
