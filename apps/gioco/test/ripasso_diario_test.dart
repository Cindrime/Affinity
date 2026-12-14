import 'package:affinity/schermate/diario.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final vuoto in [false, true]) {
    testWidgets('Diario, recupero con elenco vuoto $vuoto', (t) async {
      var n = 0;
      await apriVista(t, vuoto ? 'de' : 'fr', (g) => SchermataDiario(gioco: g), (req) async {
        if (!req.url.path.endsWith('/diario')) return http.Response('{}', 200);
        if (++n == 1) return vuoto ? http.Response('{}', 503) : http.Response('{"pagine":[{}]}', 200);
        return http.Response(vuoto ? '{"pagine":[]}' :
          '{"pagine":[{"quando":123,"lingua":"it","testo":"Test"}]}', 200);
      });
      final indietro = find.byTooltip(tr('Indietro'));
      expect(t.getSize(indietro).height, greaterThanOrEqualTo(44));
      expect(t.getRect(indietro).top, greaterThanOrEqualTo(24));
      final riprova = find.text(tr('Riprova'));
      await t.ensureVisible(riprova);
      await t.pumpAndSettle();
      await t.tap(riprova);
      await t.pumpAndSettle();
      expect(n, 2);
      expect(find.text(vuoto ? tr('Il diario di Surrexi raccoglie una pagina per ogni settimana di gioco.') : 'Test'), findsOneWidget);
      if (!vuoto) expect(find.textContaining(Lingua.nomi['it']!), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
