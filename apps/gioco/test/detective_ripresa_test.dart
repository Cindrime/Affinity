import 'package:affinity/servizi/segnalibro_storie.dart';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/copertina_caso.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Ripresa separata dai libri, episodio bloccato ancora visibile', (t) async {
    await apriVista(t, 'it', (g) {
      SegnalibroStorie.scrivi(g, 'indagine', {
        'caso': {'id': 'caso-1', 'titolo': 'A'}, 'capitolo': 1,
      });
      return SchermataDetective(gioco: g);
    }, (req) async => req.url.path == '/api/casi'
        ? http.Response('{"casi":[{"id":"caso-1","titolo":"A"},{"id":"caso-2","titolo":"B"},{"id":"caso-3","titolo":"C","saga":{"id":"s","episodio":2}}]}', 200)
        : http.Response('{}', 404));
    final ripresa = t.widget<RiquadroCaso>(find.byType(RiquadroCaso));
    expect(ripresa.id, 'caso-1');
    expect(ripresa.azione, tr('Riprendi'));
    await t.drag(find.byType(ListView).first, const Offset(0, -170));
    await t.pump();
    final libri = t.widgetList<LibroCaso>(find.byType(LibroCaso));
    expect(libri.map((l) => l.id), ['caso-2', 'caso-3']);
    expect(libri.last.nastro, tr("Dopo l'episodio {n}", {'n': 1}));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
