import 'dart:async';

import 'package:affinity/schermate/party_hub.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  test('Party TV resta sul dominio web del gioco, senza inoltrare parametri', () {
    expect(indirizzoPartyTV().toString(), 'https://cindrime.eu/party/');
    final anteprima = Uri.parse('https://preview.example:8443/gioco/?e=123#prova');
    expect(indirizzoPartyTV(paginaWeb: anteprima).toString(),
        'https://preview.example:8443/party/');
  });

  for (final l in Lingua.supportate) {
    testWidgets('Party TV da ospite, interruttore e testo grande in $l', (t) async {
      addTearDown(() => AspettoRemoto.imposta());
      await apriVista(t, l, (g) {
        g.account.ospitiSpenti = true;
        return SchermataPartyHub(gioco: g);
      }, (_) async => http.Response('{}', 503));
      final tv = find.text('Party TV');
      // A 320 px con testo al 130% la terza carta può ancora non essere
      // costruita dalla ListView. Raggiungila come farebbe un giocatore.
      final elenco = find.descendant(
          of: find.byType(SchermataPartyHub), matching: find.byType(Scrollable)).first;
      await t.scrollUntilVisible(tv, 100, scrollable: elenco);
      await t.pumpAndSettle();
      expect(tv.hitTestable(), findsOneWidget);
      expect(find.textContaining(tr('{n} giocatori', {'n': '2–10'})), findsOneWidget);
      expect(find.textContaining('Apri il tabellone'), l == 'it' ? findsOneWidget : findsNothing);
      expect(t.takeException(), isNull);
      AspettoRemoto.imposta(regole: {'funzioni.party_tv': false});
      await t.pumpAndSettle();
      expect(find.text('Party TV', skipOffstage: false), findsNothing);
      final locale = find.text(tr('Un telefono sul tavolo'));
      await t.scrollUntilVisible(locale, -100, scrollable: elenco);
      await t.pumpAndSettle();
      expect(locale.hitTestable(), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('Party TV apre il browser una sola volta e offre il link se non parte', (t) async {
    await apriVista(t, 'it', (g) => SchermataPartyHub(gioco: g),
        (_) async => http.Response('{}', 503));
    t.view.physicalSize = const Size(430, 932);
    await t.pumpAndSettle();
    const browser = MethodChannel('plugins.flutter.io/url_launcher');
    final richieste = <String>[];
    final esito = Completer<bool>();
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(browser, (call) async {
      richieste.add(call.arguments['url'] as String);
      if (richieste.length == 1) return esito.future;
      return true;
    });
    final tv = find.text('Party TV');
    await t.tap(tv);
    await t.tap(tv);
    await t.pump();
    expect(richieste, ['https://cindrime.eu/party/']);
    esito.complete(false);
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(t.widget<SelectableText>(find.byType(SelectableText)).data,
        'https://cindrime.eu/party/');
    await t.tap(find.text(tr('Chiudi')));
    await t.pumpAndSettle();
    await t.tap(tv);
    await t.pumpAndSettle();
    expect(richieste.length, 2);
    expect(find.byType(AlertDialog), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
