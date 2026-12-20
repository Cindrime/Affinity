import 'dart:async';
import 'dart:convert';
import 'package:affinity/main.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets(
      'Daily spiega il costo in classifica prima della scelta e non offre video',
      (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = await preparaGioco(t);
    g.progressi.gettoni = 1;
    final iniziale = g.progressi.monete;
    final e = g.catalogo.base.first;
    await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: SchermataPartita(gioco: g, enigma: e, modo: Modo.daily)));
    await t.pump();
    for (var i = 1; i < e.indizi.length; i++) {
      await t.tap(find.text('Indizio'));
      await t.pump(const Duration(milliseconds: 350));
      await t.tap(find.text('Tocca ancora'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 450));
    }
    await t.tap(find.textContaining('Extra').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    final avviso = find.textContaining('A parità di indizi');
    final gettone = find.textContaining('Usa un gettone');
    expect(t.getTopLeft(avviso).dy, lessThan(t.getTopLeft(gettone).dy));
    expect(find.textContaining('Guarda un video'), findsNothing);
    expect(find.textContaining('monete (ne hai'), findsOneWidget);
    Navigator.of(t.element(avviso)).pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 450));
    expect(g.progressi.monete, iniziale);
    expect(g.progressi.gettoni, 1);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Daily invia anche gli extra e conserva i pari merito del server',
      (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final invii = <Map<String, dynamic>>[];
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (req.url.path != '/api/daily/esito') return http.Response('{}', 503);
      invii.add(jsonDecode(req.body) as Map<String, dynamic>);
      return http.Response(
          jsonEncode({
            'su': 3,
            'primi': [
              for (final nome in ['Anna', 'Nora'])
                {
                  'chi': nome,
                  'posto': 1,
                  'risolta': true,
                  'indizi': 5,
                  'extra': 2,
                  'tentativi': 3
                },
              {'chi': 'Luca', 'risolta': true, 'indizi': 5, 'tentativi': 4},
            ]
          }),
          200);
    }));
    final stato = Gioco.statoMotore.value;
    addTearDown(() => Gioco.statoMotore.value = stato);
    Gioco.statoMotore.value = null;
    await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
    await t.pump();
    final p = Partita(g.catalogo.base.first, g.sasd, modo: Modo.daily);
    while (p.altriIndizi) {
      p.mostraIndizio();
    }
    p.mostraExtra();
    p.mostraExtra();
    p.prova(p.enigma.parola);
    unawaited(mostraFineGioco(
        t.element(find.byType(SchermataBenvenuto)), p, g, const Ricompensa()));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(invii.single['extra'], 2);
    expect(invii.single['indizi'], 5);
    expect(invii.single['risolta'], isTrue);
    expect(
        find.text('1. Nora · 5 indizi, 2 extra, 3 tentativi'), findsOneWidget);
    expect(find.text('3. Luca · 5 indizi, 4 tentativi'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
