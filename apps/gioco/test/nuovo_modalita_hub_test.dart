import 'package:affinity/schermate/modalita_hub.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Altri modi di giocare si apre e si richiude in $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataModalita(gioco: g),
          (_) async => http.Response('', 204));
      final titolo = find.textContaining(tr('Altri modi di giocare'));
      await t.scrollUntilVisible(titolo, 140, scrollable: find.byType(Scrollable).first);
      await t.pump();
      final riga = find.ancestor(of: titolo, matching: find.byType(Row)).first;
      Finder azione(String testo) => find.descendant(of: riga, matching: find.text(tr(testo)));
      await t.tap(azione('Apri'));
      await t.pump();
      expect(find.text(tr('Categorie')), findsWidgets);
      await t.tap(azione('Chiudi'));
      await t.pump();
      expect(azione('Apri'), findsOneWidget);
      expect(find.text(tr('Categorie')), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
