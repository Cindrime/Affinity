import 'dart:async';
import 'package:affinity/servizi/modi.dart';
import 'package:affinity/schermate/infinito.dart';
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/prova.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets(
      'Minigiochi rispetta ordine, interruttori e voci nascoste del catalogo',
      (t) async {
    addTearDown(() => AspettoRemoto.imposta());
    AspettoRemoto.imposta(regole: {
      'ordine.minigiochi': ['ponte', 'filo'],
      'funzioni.intruso': false,
      'nascosti.minigiochi': ['catena', 'ordina', 'svela'],
    });
    await apriVista(t, 'it', (g) => SchermataMinigiochi(gioco: g),
        (_) async => http.Response('{}', 503));
    expect(SchermataMinigiochi.riepilogo, startsWith('Ponte'));
    expect(SchermataMinigiochi.riepilogo, contains('Filo'));
    expect(SchermataMinigiochi.riepilogo, isNot(contains('Intruso')));
    expect(SchermataMinigiochi.riepilogo, isNot(contains('Catena')));
    expect(find.byType(TesseraCeleste), findsNWidgets(2));
    // affiancate o una sotto l'altra, Ponte viene prima di Filo
    final ponte = t.getTopLeft(find.text('Ponte')), filo = t.getTopLeft(find.text('Filo'));
    if (!MinigiocoDelGiorno.e('filo')) expect(ponte.dy < filo.dy || ponte.dx < filo.dx, isTrue);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Al contrario mostra la parola intera sopra il campo su 320 × 568',
      (t) async {
    await apriVista(t, 'it', (g) => SchermataContrario(gioco: g),
        (_) async => http.Response('{}', 503));
    final parola = find
        .descendant(of: find.byType(ListView), matching: find.byType(FittedBox))
        .first;
    expect(t.getTopLeft(parola).dy,
        greaterThanOrEqualTo(t.getTopLeft(find.byType(ListView)).dy));
    expect(t.getBottomLeft(parola).dy,
        lessThanOrEqualTo(t.getBottomLeft(find.byType(ListView)).dy));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Prova ripresa, una vecchia vittoria non annulla la resa',
      (t) async {
    final g = await apriVista(t, 'it', (g) {
      final enigmi = g.enigmiProva();
      g.progressi.provaInCorso = {
        'grado': g.progressi.gradoIndice + 1,
        'ids': enigmi.map((e) => e.id).toList(),
        'esiti': [null, null, null],
      };
      g.progressi.risolti.add(enigmi.first.id);
      return SchermataProva(gioco: g);
    }, (_) async => http.Response('{}', 503));
    final inizia = find.text('Inizia la prova');
    await t.scrollUntilVisible(inizia, 140);
    await t.pumpAndSettle();
    final avvia = t
        .widget<PulsanteOro>(
            find.ancestor(of: inizia, matching: find.byType(PulsanteOro)))
        .onTap!;
    avvia();
    avvia();
    await t.pumpAndSettle();
    final pagina = find.byType(SchermataPartita);
    expect(find.byType(SchermataPartita, skipOffstage: false), findsOneWidget);
    final partita = t.widget<SchermataPartita>(pagina);
    partita.onFine!(Partita(partita.enigma, g.sasd)..arrenditi());
    Navigator.of(t.element(pagina)).pop();
    await t.pumpAndSettle();
    expect(g.progressi.provaRitento, isNotNull);
    expect(g.progressi.provaInCorso, isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('Ritiro unico e proposta ancora visibile dopo errore', (t) async {
    var ritiri = 0;
    final risposta = Completer<http.Response>();
    await apriVista(t, 'it', (g) => SchermataMieProposte(gioco: g), (r) async {
      if (r.url.path.endsWith('/proposte'))
        return http.Response(
            '{"proposte":[{"id":"a","stato":"in_attesa_admin","parola":"luna"}]}',
            200);
      if (r.url.path.endsWith('/proposta-ritira')) {
        ritiri++;
        return risposta.future;
      }
      return http.Response('{}', 503);
    }, registrato: true);
    final ritira = find.text('Ritira');
    await t.tap(ritira);
    await t.tap(ritira);
    await t.pump();
    expect(ritiri, 1);
    risposta.complete(http.Response('{}', 503));
    await t.pump();
    await t.pump();
    expect(ritira, findsOneWidget);
    expect(
        t
            .widget<TextButton>(
                find.ancestor(of: ritira, matching: find.byType(TextButton)))
            .onPressed,
        isNotNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('Infinito richiede tre lettere, anche con simboli e spazi',
      (t) async {
    await apriVista(t, 'fr', (g) => SchermataInfinito(gioco: g),
        (_) async => http.Response('{}', 503));
    final campo = find.byType(EditableText);
    await t.enterText(campo, 'à — 3');
    await t.testTextInput.receiveAction(TextInputAction.go);
    await t.pumpAndSettle();
    expect(find.text(tr('Scrivi un tema (almeno 3 lettere).')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets(
      'Catena mantiene la parola di partenza visibile sullo schermo piccolo',
      (t) async {
    await apriVista(t, 'it', (g) => SchermataCatena(gioco: g),
        (_) async => http.Response('{}', 503));
    final lista = find.byType(ListView);
    final ultima = find.descendant(
        of: lista,
        matching: find
            .byWidgetPredicate((w) => w is Text && w.style?.fontSize == 22));
    expect(ultima, findsOneWidget);
    final r = t.getRect(ultima);
    expect(r.top, greaterThanOrEqualTo(t.getRect(lista).top));
    expect(r.bottom, lessThanOrEqualTo(t.getRect(lista).bottom));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('Ordina controlla una sola volta e non salta manche', (t) async {
    await apriVista(t, 'it', (g) => SchermataOrdina(gioco: g),
        (_) async => http.Response('{}', 503));
    final controlla = t
        .widget<PulsanteOro>(find.ancestor(
            of: find.text('Controlla'), matching: find.byType(PulsanteOro)))
        .onTap!;
    controlla();
    await t.pump();
    final titolo = find.textContaining('Manche 1 di 5');
    final punteggio = t.widget<Text>(titolo).data;
    controlla();
    await t.pump();
    expect(t.widget<Text>(titolo).data, punteggio);
    final avanti = t
        .widget<PulsanteOro>(find.ancestor(
            of: find.text('Avanti'), matching: find.byType(PulsanteOro)))
        .onTap!;
    avanti();
    avanti();
    await t.pump();
    expect(find.textContaining('Manche 2 di 5'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
