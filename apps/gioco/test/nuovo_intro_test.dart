import 'package:affinity/schermate/intro.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'package:affinity/schermate/allenamento.dart';
void main() {
  testWidgets('Svelare conclude esplicitamente la prima partita', (t) async {
    await apriVista(t, 'fr', (g) => SchermataIntro(gioco: g, dopo: const SizedBox()),
        (_) async => http.Response('{}', 503));
    final vista = find.byType(Allenamento);
    final partita = t.widget<Allenamento>(vista);
    partita.onFine!('svelata', 1, 0);
    await t.pump();
    await t.pumpWidget(Directionality(textDirection: TextDirection.ltr,
        child: partita.azioni(t.element(vista))));
    expect(find.text('Première partie terminée'), findsOneWidget);
    expect(find.text(tr('Continua')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
