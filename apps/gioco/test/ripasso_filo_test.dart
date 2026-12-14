import 'package:affinity/schermate/filo.dart';
import 'package:affinity/servizi/categorie_nomi.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['vuoto', 'nuovo', 'ipotesi']) {
    testWidgets('Filo offline $stato', (t) async {
      Filo? filo;
      await apriVista(t, stato == 'ipotesi' ? 'fr' : 'de', (g) {
        if (stato == 'vuoto') {
          g.catalogo.base.clear();
          g.catalogo.extra.clear();
        }
        if (stato == 'ipotesi') {
          filo ??= Filo.crea(g.catalogo.liberi, (e) => g.temi[e.parolaItaliana], g.progressi.risolti)!
            ..registra(true)..registra(false);
        }
        return SchermataFilo(gioco: g, filo: filo);
      }, (req) async => http.Response('{}', 503));
      if (stato == 'vuoto') {
        expect(find.text(tr('Non ci sono abbastanza enigmi per un filo.')), findsOneWidget);
      } else {
        expect(find.bySemanticsLabel(RegExp(RegExp.escape(tr('Tema nascosto')))), findsOneWidget);
        final azione = find.text(tr(filo == null ? 'Inizia il filo' : 'Indovina il filo'));
        await t.scrollUntilVisible(azione, 140);
        await t.pumpAndSettle();
        if (filo != null) {
          await t.tap(azione);
          await t.pumpAndSettle();
          expect(find.text(nomeCategoria(filo!.scelte.first)), findsWidgets);
          expect(filo!.ipotesi, isNull);
        }
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
