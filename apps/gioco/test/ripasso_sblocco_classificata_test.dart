import 'package:affinity/schermate/sblocco_classificata.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('sblocco_classificata offline $lingua', (t) async {
      final conclusi = <String>[];
      late VoidCallback salta;
      double? secondi;
      final percorso = lingua == 'de' ? 'test' : null;
      await apriVista(t, lingua, (g) => SbloccoClassificata(
          percorso: percorso, concludi: conclusi.add,
          builder: (_, tempo, completa) {
            secondi = tempo;
            salta = completa;
            return Text(tr('Indietro'));
          }),
          (req) async => http.Response('{}', 503));
      expect(secondi, percorso == null ? isNull : equals(15));
      salta();
      await t.pump();
      expect(conclusi, [if (percorso != null) percorso]);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      salta();
      await t.pump(const Duration(seconds: 5));
    });
  }
}
