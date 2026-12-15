import 'package:affinity/schermate/diario.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final valido in [true, false]) {
    testWidgets('Riapertura Diario, prima risposta valida $valido', (t) async {
      final lingue = <String>[];
      final g = await apriVista(t, 'fr', (g) => SchermataDiario(gioco: g), (req) async {
        if (req.url.path != '/api/diario') return http.Response('{}', 503);
        final lingua = req.url.queryParameters['lingua']!;
        lingue.add(lingua);
        if (!valido && lingue.length == 1) return http.Response('{}', 503);
        return http.Response('{"pagine":[{"testo":"$lingua"}]}', 200);
      });
      Future<void> riapri() async {
        Navigator.of(t.element(find.byType(SchermataDiario))).pushReplacement(
            PageRouteBuilder<void>(pageBuilder: (_, a, b) => SchermataDiario(gioco: g)));
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        await t.pump();
      }
      await riapri();
      expect(find.text('fr'), findsOneWidget);
      expect(lingue, valido ? ['fr'] : ['fr', 'fr']);
      await t.runAsync(() => Lingua.scegli('de'));
      await riapri();
      expect(find.text('de'), findsOneWidget);
      expect(lingue.last, 'de');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
