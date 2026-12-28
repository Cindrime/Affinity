import 'dart:io';
import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/modi.dart';
import 'package:affinity/servizi/segnalibro_storie.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('Sospensioni in Avventura e nelle sfide al boss', (t) async {
    final g = await preparaGioco(t);
    final mondo = mondiAvventura(g).first;
    Modi(g.progressi).ricordaMondi({mondo.tema: mondo.tappe}, {mondo.tema});
    g.progressi.avventura[mondo.tappe.first] = 3;
    final prima = Map.of(g.progressi.avventura);
    final esclusi = {mondo.livelli.first.id, bossDi(g, mondo).id};
    g.catalogoFermi.addAll(esclusi);
    final corrente = mondiAvventura(g).firstWhere((m) => m.tema == mondo.tema);
    expect(corrente.livelli.map((e) => e.id).toSet(), hasLength(10));
    expect(corrente.livelli.any((e) => esclusi.contains(e.id)), isFalse);
    expect(esclusi.contains(bossDi(g, corrente).id), isFalse);
    expect(corrente.tappe, mondo.tappe);
    expect(g.progressi.avventura, prima);
    g.catalogoFermi.clear();
    expect(g.progressi.avventura, prima);
    expect(mondiAvventura(g).first.livelli.first.id, mondo.livelli.first.id);
    expect(mondiAvventura(g).first.tappe, mondo.tappe);
  });

  testWidgets('Sospensioni in Intruso e Costellazioni', (t) async {
    final g = await preparaGioco(t);
    g.catalogoFermi.addAll(g.catalogo.tutti.map((e) => e.id));
    await t.pumpWidget(
        MaterialApp(theme: temaAffinity, home: SchermataIntruso(gioco: g)));
    await t.pump();
    expect(find.textContaining('Intruso non è ancora pronto'), findsOneWidget);
    await t.pumpWidget(MaterialApp(
        theme: temaAffinity, home: SchermataCostellazioni(gioco: g)));
    await t.pump();
    expect(
        find.textContaining('0 costellazioni complete su 0.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('Intruso con i soli contenuti inclusi e i sei dizionari reali',
      (t) async {
    final g = await preparaGioco(t, server: MockClient((req) async {
      final path = req.url.path;
      if (path.startsWith('/api/motore/')) {
        final file = File('../../data/${path.substring(5)}');
        return http.Response.bytes(await file.readAsBytes(), 200);
      }
      return http.Response('{}', 404);
    }));
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final l in ['it', 'en', 'fr', 'es', 'pt', 'de']) {
      await t.runAsync(() async {
        await Lingua.scegli(l);
        await g.usaMotoreLingua(l);
      });
      expect(g.linguaMotore, l);
      expect(g.catalogo.aehtra, isEmpty);
      final parole = {for (final e in g.catalogo.liberi) e.parola};
      await t.pumpWidget(
          MaterialApp(theme: temaAffinity, home: SchermataIntruso(gioco: g)));
      await t.pump();
      final scelte =
          find.byWidgetPredicate((w) => w is Text && parole.contains(w.data));
      expect(scelte, findsNWidgets(5), reason: l);
      expect(
          t.widgetList<Text>(scelte).map((w) => w.data).toSet(), hasLength(5));
      await t.tap(scelte.first);
      await t.pump();
      await t.pump(const Duration(milliseconds: 1400));
      // Il risultato resta leggibile anche dopo la vecchia scadenza.
      expect(find.byKey(const ValueKey(0)), findsOneWidget, reason: l);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget, reason: l);
      await t.tap(find.text(tr('Avanti')));
      await t.pump();
      expect(find.byKey(const ValueKey(1)), findsOneWidget, reason: l);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    }
    await t.runAsync(() => Lingua.scegli('it'));
  });

  testWidgets(
      'Avventura conserva stelle, forziere, boss e mondo successivo dopo lingua e rotazione',
      (t) async {
    final g = await preparaGioco(t);
    const tema = 'Verdure e cucina';
    final mondi = mondiAvventura(g);
    final m = mondi.firstWhere((m) => m.tema == tema);
    final n = mondi.indexOf(m);
    expect(n, lessThan(mondi.length - 1));
    for (final e in m.livelli) {
      g.progressi.avventura[e.id] = 3;
    }
    final prima = Map.of(g.progressi.avventura);
    await SegnalibroStorie.scrivi(
        g, 'mondo', {'tema': tema, 'enigma': m.livelli.last.id});
    final monete = g.progressi.monete;
    for (final l in ['it', 'en', 'fr', 'es', 'pt', 'de', 'it']) {
      g.catalogo.usaLingua(l);
      final attuale = mondiAvventura(g).firstWhere((m) => m.tema == tema);
      expect(attuale.livelli.map((e) => e.id), m.tappe);
      expect(attuale.livelli.every((e) => e.lingua == l), isTrue);
      await t.pumpWidget(
          MaterialApp(theme: temaAffinity, home: SchermataAvventura(gioco: g)));
      await t.pump();
      expect(find.text(' 30/30'), findsOneWidget, reason: l);
      expect(find.text('Tocca per aprirlo!'), findsOneWidget);
      expect(find.textContaining('2 minuti'), findsOneWidget);
      expect(Modi(g.progressi).mondiAperti, contains(mondi[n + 1].tema));
      await t.pumpWidget(const SizedBox());
    }
    await g.progressi.salva();
    g.progressi.applica(g.progressi.toJson());
    final id = m.tappe.first;
    g.catalogo.base.removeWhere((e) => e.id == id);
    final ruotato = mondiAvventura(g).firstWhere((m) => m.tema == tema);
    expect(ruotato.livelli.map((e) => e.id).toSet(), hasLength(10));
    expect(ruotato.livelli.map((e) => e.id), isNot(contains(id)));
    expect(ruotato.tappe, m.tappe);
    await t.pumpWidget(
        MaterialApp(theme: temaAffinity, home: SchermataAvventura(gioco: g)));
    await t.pump();
    expect(find.text(' 30/30'), findsOneWidget);
    expect(find.textContaining('2 minuti'), findsOneWidget);
    expect(g.progressi.avventura, prima);
    expect(g.progressi.monete, monete);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
