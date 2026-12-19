import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets(
      'La protezione indica la qualità effettiva anche se il motivo resta uguale',
      (t) async {
    addTearDown(() {
      GraficaVfx.simula();
      GraficaVfx.tiepidoEco.value = true;
    });
    await apriVista(t, 'it', (g) => SchermataImpostazioni(gioco: g),
        (_) async => http.Response('{}', 503));
    await GraficaVfx.imposta(QualitaVfx.ultra);
    GraficaVfx.tiepidoEco.value = false;
    GraficaVfx.simula(calore: 1);
    await t.pump();
    await t.scrollUntilVisible(find.textContaining('Grafica temporanea'), 100,
        scrollable: find.byType(Scrollable).first);
    expect(
        find.textContaining('Grafica temporanea · Standard'), findsOneWidget);
    GraficaVfx.tiepidoEco.value = true;
    await t.pump();
    expect(find.textContaining('Grafica temporanea · Eco'), findsOneWidget);
    GraficaVfx.simula();
    await t.pump();
    expect(find.textContaining('Grafica temporanea'), findsNothing);
    expect(GraficaVfx.qualita.value, QualitaVfx.ultra);
    await GraficaVfx.imposta(QualitaVfx.standard);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'I moduli di accesso e registrazione non si scambiano le password',
      (t) async {
    await apriVista(t, 'it', (g) => SchermataBenvenuto(gioco: g),
        (_) async => http.Response('{}', 503));
    Future<void> premi(String testo) async {
      final pulsante = find.text(testo).last;
      await t.ensureVisible(pulsante);
      await t.pump();
      await t.tap(pulsante);
      await t.pumpAndSettle();
    }

    await premi('Crea account');
    expect(t.getTopLeft(find.text('Crea il tuo account')).dy,
        greaterThanOrEqualTo(24));
    await t.tap(find.byTooltip('Indietro'));
    await t.pumpAndSettle();
    await premi('Ho già un account');
    await t.enterText(find.byType(EditableText).last, 'esempio');
    await premi('Non hai un account? Creane uno');
    expect(
        t.widget<EditableText>(find.byType(EditableText).at(2)).controller.text,
        isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
