import 'dart:async';
import 'package:affinity/widget/scheletro.dart';
import 'package:affinity/schermate/online.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Classifica, scheletro fino alla risposta', (t) async {
    final risposta = Completer<http.Response>();
    await apriVista(t, 'de', (g) => SchermataClassifica(gioco: g),
        (req) async => req.url.path.endsWith('/classifica')
            ? await risposta.future
            : http.Response('{}', 200),
        registrato: true);
    expect(find.byType(Scheletro), findsOneWidget);
    expect(find.bySemanticsLabel(tr('Caricamento…')), findsOneWidget);
    risposta.complete(http.Response('{}', 200));
    await t.pumpAndSettle();
    expect(find.byType(Scheletro), findsNothing);
    expect(find.text(tr('Ancora nessuno qui: gioca una partita!')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets("Classifica con servizio indisponibile", (t) async {
    await apriVista(t, "fr", (g) => SchermataClassifica(gioco: g),
        (req) async => http.Response("{}", 503), registrato: true);
    await t.pumpAndSettle();
    expect(find.text(tr("Riprova")), findsWidgets);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
  for (final lingua in ['de', 'fr']) {
    testWidgets('online offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => lingua == 'de'
          ? SchermataClassifica(gioco: g, prova: const {})
          : SchermataTorneo(gioco: g),
          (req) async => http.Response('{}', 503));
      if (lingua == 'de') {
        expect(find.text(tr('Ancora nessuno qui: gioca una partita!')), findsOneWidget);
        expect(find.byIcon(Icons.public_rounded), findsOneWidget);
        expect(find.text(tr('Tutti')), findsOneWidget);
        expect(find.byIcon(Icons.people_alt_rounded), findsOneWidget);
        await t.tap(find.text(tr('Amici')));
        await t.pumpAndSettle();
        expect(find.text(tr('Ancora nessuno qui: gioca una partita!')), findsOneWidget);
      } else {
        expect(find.text(tr('Tornei')), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
