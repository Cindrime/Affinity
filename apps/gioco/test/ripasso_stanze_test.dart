import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('2v2: esito leggibile anche senza il glifo della stella in $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataStanze(gioco: g, prova: const {
        'modo': '2v2', 'round': 2, 'finito': true, 'vince': 'B',
        'giocatori': [
          {'nick': 'uno', 'squadra': 'A', 'punti': 0, 'io': true},
          {'nick': 'due', 'squadra': 'B', 'punti': 1},
          {'nick': 'tre', 'squadra': 'A', 'punti': 0},
          {'nick': 'quattro', 'squadra': 'B', 'punti': 1},
        ],
        'esiti': [
          {'round': 0, 'A': 92, 'B': 92, 'vince': '-', 'righe': []},
          {'round': 1, 'A': 258, 'B': 259, 'vince': 'B', 'righe': []},
        ],
      }), (_) async => http.Response('{}', 503), registrato: true);
      final pari = find.text(tr('Pareggio!'));
      await t.scrollUntilVisible(pari, 110, scrollable: find.byType(Scrollable).first);
      expect(pari, findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsWidgets);
      await t.ensureVisible(find.textContaining('258'));
      await t.pump();
      // Il lettore può raggruppare il risultato con il numero dell'enigma.
      final esito = tr('Vince la squadra {vince}!', {'vince': 'B'});
      expect(find.bySemanticsLabel(RegExp(RegExp.escape(esito))), findsWidgets);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('stanze offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataStanze(gioco: g),
          (req) async => http.Response('{}', 503), registrato: true);
      await t.tap(find.text(tr('Entra con codice')));
      await t.pumpAndSettle();
      final campo = find.byType(EditableText);
      await t.enterText(campo, '12');
      t.view.viewInsets = const FakeViewPadding(bottom: 180);
      await t.pump();
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      final errore = find.text(tr('Il codice ha 5 cifre.'));
      expect(errore, findsOneWidget);
      await t.enterText(campo, '12345');
      await t.pump();
      expect(errore, findsNothing);
      t.view.resetViewInsets();
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
