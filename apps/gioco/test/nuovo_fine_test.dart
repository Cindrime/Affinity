import 'dart:async';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final pratica in [true, false]) {
    testWidgets('Risultato con allenamento $pratica', (t) async {
      const base = ValueKey('base');
      final g = await apriVista(t, pratica ? 'fr' : 'de',
          (_) => const SizedBox(key: base), (_) async => http.Response('{}', 503));
      final p = Partita(g.catalogo.base.first, g.sasd)..arrenditi();
      unawaited(mostraFineGioco(t.element(find.byKey(base)), p, g,
          const Ricompensa(esperienza: 100), senzaPremi: pratica, unoSolo: true));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final indizi = find.text(tr('Indizi usati'));
      await t.ensureVisible(indizi);
      await t.pump();
      expect(indizi, findsOneWidget);
      expect(find.text('${p.indiziUsati}/${p.indiziTotali}'), findsOneWidget);
      expect(find.text(tr('Punti esperienza')), pratica ? findsNothing : findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
