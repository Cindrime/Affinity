import 'package:affinity/schermate/costellazione_personale.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
void main() {
  testWidgets('Chiudi torna alla costellazione senza trascinare', (t) async {
    await apriVista(t, 'fr', (g) {
      g.progressi.risolti.add('test-assente');
      return CostellazionePersonale(gioco: g);
    }, (_) async => http.Response('{}', 503));
    await t.tap(find.text(tr('Archivio')));
    await t.pumpAndSettle();
    expect(find.text(tr('Scoperta archiviata')), findsOneWidget);
    await t.tap(find.byTooltip(tr('Chiudi')));
    await t.pumpAndSettle();
    expect(find.text(tr('Scoperta archiviata')), findsNothing);
    expect(find.text(tr('Archivio')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
