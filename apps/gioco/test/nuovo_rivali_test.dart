import 'package:affinity/schermate/rivali.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'package:affinity/tema.dart' show ErroreCaricamento;

void main() {
  testWidgets('Rivali usa un errore leggibile e consente il nuovo tentativo', (t) async {
    await apriVista(t, 'de', (g) => SafeArea(child: DefaultTextStyle(
        style: const TextStyle(fontSize: 14), child: RivaliClassica(gioco: g))),
        (_) async => http.Response('HTTP 503', 503), registrato: true);
    await t.pumpAndSettle();
    expect(find.byType(ErroreCaricamento), findsOneWidget);
    expect(find.textContaining('503'), findsNothing);
    expect(find.text(tr('Riprova')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
