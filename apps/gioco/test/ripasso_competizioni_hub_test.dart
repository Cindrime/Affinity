import 'package:affinity/schermate/competizioni_hub.dart';
import 'package:affinity/schermate/lega.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['dati', 'vuoto', 'errore']) {
    testWidgets('Competizioni con tornei $stato', (t) async {
      var n = 0;
      await apriVista(t, stato == 'dati' ? 'de' : 'fr', (g) => SchermataCompetizioni(gioco: g), (req) async {
        if (!req.url.path.endsWith('/tornei')) return http.Response('{}', 200);
        n++;
        if (stato == 'errore') return http.Response('{}', 503);
        return http.Response(stato == 'vuoto' ? '{"tornei":[]}' :
          '{"tornei":[],"circuito_annuale":{"ticket_settimanali":2}}', 200);
      }, registrato: true);
      expect(n, 1);
      expect(t.getSize(find.byTooltip(tr('Indietro'))).height, greaterThanOrEqualTo(44));
      expect(t.getRect(find.text(tr('Competizioni'))).top, greaterThanOrEqualTo(24));
      final lega = find.text(tr('La tua lega'));
      final lista = find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first;
      await t.scrollUntilVisible(lega, 160, scrollable: lista);
      await t.pumpAndSettle();
      await t.tap(lega);
      await t.pumpAndSettle();
      expect(find.byType(SchermataLega), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 15));
    });
  }
}
