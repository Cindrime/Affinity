import 'package:affinity/schermate/avventura_espansione.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['vuoto', 'incoerente', 'dati']) {
    testWidgets('Espansione offline, $stato', (t) async {
      await apriVista(t, stato == 'vuoto' ? 'fr' : 'de', (g) {
        final e = g.catalogo.liberi.first;
        return SchermataAvventuraEspansione(gioco: g, enigmi: [e], anteprima: true,
          pacchetto: {'id':'test', 'titolo':'Test', 'avventura': {
            'scena':'osservatorio', 'prologo':'Test', 'premio':'Test',
            'tappe':[if (stato != 'vuoto') {'enigma':e.id, 'titolo':'Test'}],
            'capitoli':[{'titolo':'Test', 'tappe':[stato == 'incoerente' ? 'assente' : e.id]}],
          }});
      }, (req) async => http.Response('{}', 503));
      if (stato == 'dati') {
        await t.scrollUntilVisible(find.text('1. Test'), 120);
        await t.pumpAndSettle();
        expect(find.text(tr('La prossima scoperta')), findsOneWidget);
      } else {
        expect(find.text(tr("Enigma non disponibile su questo telefono: aggiorna l'app.")), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
