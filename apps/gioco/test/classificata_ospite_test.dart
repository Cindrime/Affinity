import 'package:affinity/schermate/home.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('La Classificata indica il requisito di accesso agli ospiti', (t) async {
    final pc = Gioco.pcPerProva;
    Gioco.pcPerProva = true;
    addTearDown(() => Gioco.pcPerProva = pc);
    await apriVista(t, 'it', (g) => SchermataHome(gioco: g),
        (_) async => http.Response('{}', 503));
    expect(find.text('Classificata · 0/10'), findsNothing);
    await t.tap(find.text('Classificata'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Accedi e vinci in Classica 1v1 su 10 enigmi diversi per sbloccare la Classificata.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
