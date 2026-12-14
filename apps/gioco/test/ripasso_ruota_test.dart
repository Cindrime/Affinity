import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'package:affinity/servizi/dati.dart' show Progressi;
void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('ruota offline $lingua', (t) async {
      await apriVista(t, lingua, (g) {
        g.progressi.monete = 0;
        g.progressi.ruotaGiorno = lingua == 'de' ? null : Progressi.giorno(DateTime.now());
        return SchermataRuota(gioco: g);
      },
          (req) async => http.Response('{}', 503));
      final invito = find.text(tr(lingua == 'de' ? 'GIRO GRATUITO' : 'GIÀ USATO'));
      await t.ensureVisible(invito);
      await t.pump();
      expect(invito.hitTestable(), findsOneWidget);
      expect(find.text(tr('Monete insufficienti')), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
