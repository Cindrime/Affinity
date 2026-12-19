import 'dart:async';
import 'package:affinity/schermate/altre_modalita.dart';
import 'package:affinity/schermate/modalita_hub.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/widget/carta_daily.dart';
import 'package:affinity/widget/scena_destinazione.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Un Daily lento non copre il catalogo aperto nel frattempo',
      (t) async {
    final risposta = Completer<http.Response>();
    await apriVista(t, 'it', (g) {
      unawaited(g.prefs
          .setInt('affinity-percorso-ospite-solo', g.catalogo.solo.length));
      return SchermataAltreModalita(gioco: g);
    },
        (req) async => req.url.path == '/api/daily'
            ? await risposta.future
            : http.Response('{}', 503));
    t.view.physicalSize = const Size(430, 932);
    t.platformDispatcher.textScaleFactorTestValue = 1;
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(CartaDaily)).height, lessThan(154));
    await t.tap(find.text('Gioca il Daily'));
    await t.pump();
    expect(find.text('Caricamento…'), findsOneWidget);
    await t.tap(find.text('Solo Mode'));
    await t.pumpAndSettle();
    expect(find.byType(SchermataModalita), findsOneWidget);
    risposta.complete(http.Response('{}', 503));
    await t.pumpAndSettle();
    expect(find.byType(SchermataPartita), findsNothing);
    expect(find.byType(SchermataModalita), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Gioca il Daily'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  for (final solo in [true, false]) {
    testWidgets(
        'Daily completato senza lucchetto o azioni attive, catalogo $solo',
        (t) async {
      await apriVista(t, 'it', (g) {
        unawaited(g.prefs
            .setInt('affinity-percorso-ospite-solo', g.catalogo.solo.length));
        g.progressi.ultimaDaily = Progressi.giorno(g.oggiDaily);
        return solo
            ? SchermataModalita(gioco: g, soloFocus: true)
            : SchermataAltreModalita(gioco: g);
      }, (_) async => http.Response('{}', 503));
      final scheda = find.byType(CartaDaily);
      await t.scrollUntilVisible(scheda, 120,
          scrollable: find.byType(Scrollable).first);
      expect(CartaDaily.avvisoCompletamento(1), endsWith('1 giorno'));
      expect(CartaDaily.avvisoCompletamento(2), endsWith('2 giorni'));
      expect(
          find.descendant(
              of: scheda, matching: find.byIcon(Icons.lock_outline_rounded)),
          findsNothing);
      expect(
          find.descendant(
              of: scheda, matching: find.byIcon(Icons.check_circle_rounded)),
          findsOneWidget);
      expect(
          t
              .widget<CartaDestinazione>(find.descendant(
                  of: scheda, matching: find.byType(CartaDestinazione)))
              .onTap,
          isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 6));
    });
  }
}
