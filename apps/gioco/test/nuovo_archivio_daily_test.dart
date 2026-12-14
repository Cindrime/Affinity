import 'package:affinity/schermate/archivio_daily.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Gioca dal primo Daily da recuperare in $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataArchivioDaily(gioco: g),
          (_) async => http.Response('{"giorni":[]}', 200));
      final comando = find.byTooltip(tr('Gioca')).first;
      await t.scrollUntilVisible(comando, 120);
      await t.pumpAndSettle();
      await t.tap(comando);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final partita = t.widget<SchermataPartita>(find.byType(SchermataPartita));
      expect(partita.unoSolo, isTrue);
      expect(partita.titolo, startsWith('DAILY · '));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
