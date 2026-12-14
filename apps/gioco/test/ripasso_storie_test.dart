import 'package:affinity/schermate/espansioni.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Storie, accesso alla biblioteca da telefono', (t) async {
    await apriVista(t, 'de', (g) => SchermataStorie(gioco: g),
        (req) async => http.Response('{}', 503));
    final invito = find.text(tr('Accedi per ritrovare le espansioni del tuo account.'));
    await t.scrollUntilVisible(invito, 150);
    await t.pump(const Duration(seconds: 1));
    expect(invito, findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  for (final vuota in [false, true]) {
    testWidgets('Biblioteca dopo errore, vuota $vuota', (t) async {
      var n = 0;
      await apriVista(t, vuota ? 'de' : 'fr',
          (g) => EspansioniNegozio(gioco: g, storie: true, soloBiblioteca: true), (req) async {
        if (!req.url.path.endsWith('/espansioni')) return http.Response('{}', 200);
        if (++n == 1) return http.Response('{}', 503);
        return http.Response(vuota ? '{"pacchetti":[]}' :
            '{"pacchetti":[{"id":"test","titolo":"Test","taglia":"S","stato":"pronto","prezzoMonete":300,"demo":{}}]}', 200);
      }, registrato: true);
      final riprova = find.text(tr('Biblioteca non disponibile. Riprova'));
      await t.ensureVisible(riprova);
      await t.pumpAndSettle();
      await t.tap(riprova);
      await t.pumpAndSettle();
      expect(n, 2);
      expect(find.text(tr('Le espansioni che acquisti compariranno qui.')), findsOneWidget);
      if (!vuota) {
        final prezzo = find.text("${trN(300, '{n} moneta', '{n} monete')} · ${tr('Prima tappa gratuita')}");
        await t.scrollUntilVisible(prezzo, 120);
        await t.pumpAndSettle();
        expect(t.getRect(prezzo).bottom, lessThanOrEqualTo(552));
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
