import 'package:affinity/schermate/studio_vfx.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('studio_vfx offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => const StudioVfx(),
          (req) async => http.Response('{}', 503));
      expect(find.byTooltip(tr('Indietro')), findsOneWidget);
      for (final testo in ['Freddo', 'Mitica', 'Personaggi']) {
        final voce = find.text(tr(testo)).last;
        await t.scrollUntilVisible(voce, 140);
        await t.pump();
        if (testo != 'Personaggi') await t.tap(voce);
        await t.pump(const Duration(milliseconds: 350));
        expect(voce, findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
