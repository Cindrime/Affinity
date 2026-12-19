import 'dart:async';
import 'dart:convert';
import 'package:affinity/schermate/online.dart';
import 'package:affinity/schermate/torneo_serale.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets(
      'Aggiornamento serale unico, conserva i risultati se la risposta è incompleta',
      (t) async {
    var letture = 0;
    final attesa = Completer<http.Response>();
    await apriVista(
        t, 'it', (g) => ListView(children: [TorneoSerale(gioco: g)]),
        (req) async {
      if (!req.url.path.endsWith('/serale')) return http.Response('{}', 200);
      if (++letture == 2) return attesa.future;
      return http.Response(
          jsonEncode({
            'attivo': true,
            'enigmi': ['nonlocale'],
            'restano': 10,
            'mio': {
              'punti': 125,
              'fatti': [0]
            }
          }),
          200);
    }, registrato: true);
    await t.pumpAndSettle();
    final aggiorna = find.byTooltip('Aggiorna');
    expect(aggiorna, findsOneWidget);
    await t.tap(aggiorna);
    await t.tap(aggiorna);
    await t.pump();
    expect(letture, 2);
    attesa.complete(http.Response('{}', 200));
    await t.pumpAndSettle();
    expect(find.textContaining('125'), findsOneWidget);
    expect(find.text('Riprova'), findsOneWidget);
    await t.tap(aggiorna);
    await t.pumpAndSettle();
    expect(letture, 3);
    expect(find.text('Riprova'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Tornei Party accetta il codice dalla tastiera e mantiene gli zeri iniziali',
      (t) async {
    final codici = <String>[];
    await apriVista(t, 'it', (g) => SchermataTorneo(gioco: g, soloParty: true),
        (req) async {
      if (req.url.path.endsWith('/torneo-preventivo-iscrizione')) {
        codici.add(jsonDecode(req.body)['codice'] as String);
        return http.Response('{}', 503);
      }
      return http.Response(
          jsonEncode({
            'capienze': [4, 8],
            'tornei': [
              {
                'id': 'p',
                'visibilita': 'party',
                'posti': 2,
                'capienza': 4,
                'stato': 'concluso',
                'codice': '0078'
              }
            ]
          }),
          200);
    }, registrato: true);
    await t.pumpAndSettle();
    final entra = find.widgetWithText(PulsanteOro, 'Entra');
    expect(t.widget<PulsanteOro>(entra).onTap, isNull);
    await t.enterText(find.byType(TextField).first, ' 003af ');
    await t.pump();
    expect(t.widget<PulsanteOro>(entra).onTap, isNotNull);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(codici, ['003AF']);
    await t.scrollUntilVisible(find.byType(CodiceInvito), 160,
        scrollable: find.byType(Scrollable).first);
    expect(t.widget<CodiceInvito>(find.byType(CodiceInvito)).codice, '0078');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
