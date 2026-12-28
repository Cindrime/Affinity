import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/coach.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'classica_indizi_test.dart' show preparaGioco;

Future<Gioco> _apri(WidgetTester t, Widget Function(Gioco) pagina,
    {MockClient? server}) async {
  t.view.physicalSize = const Size(430, 932);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final g = await preparaGioco(t,
      server: server ?? MockClient((_) async => http.Response('{}', 503)));
  await t.pumpWidget(MaterialApp(
      theme: temaAffinity, home: const Scaffold(body: Text('Partenza'))));
  Navigator.of(t.element(find.text('Partenza')))
      .push(MaterialPageRoute<bool>(builder: (_) => pagina(g)));
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
  return g;
}

Future<void> _chiudi(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 2));
}

void main() {
  testWidgets(
      'Un record resta salvato anche sotto 10 punti o con premio azzerato dal listino',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final p = Progressi(prefs);
    final saldo = p.monete;
    addTearDown(() => AspettoRemoto.imposta());
    expect(await salvaRecordMini(p, 'ordina', 5), isTrue);
    expect(Progressi(prefs).recordMini['ordina'], 5);
    AspettoRemoto.imposta(regole: {
      'listino': {
        'premi': {'minigioco': 0}
      }
    });
    expect(await salvaRecordMini(p, 'svela', 220), isTrue);
    expect(await salvaRecordMini(p, 'svela', 120), isFalse);
    final ripresa = Progressi(prefs);
    expect(ripresa.recordMini['svela'], 220);
    expect(ripresa.monete, saldo);
  });

  testWidgets(
      'Tempo esaurito con Rivela aperto: il riepilogo riporta alla schermata di partenza',
      (t) async {
    // Il primo commento finale legge le frasi dal bundle, fuori dal
    // tempo simulato che useremo per il conto alla rovescia.
    await t.runAsync(CoachGioco.carica);
    await _apri(
        t,
        (g) => SchermataPartita(
            gioco: g,
            enigma: g.catalogo.base.first,
            modo: Modo.classic,
            classica: true,
            allenamentoOffline: true,
            limite: const Duration(seconds: 3),
            etichettaUscita: 'Torna alla mappa'));
    await t.tap(find.text('Rivela'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Rivelare la parola?'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Rivelare la parola?', skipOffstage: false), findsNothing);
    await t.tap(find.text('Torna alla mappa'));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Partenza'), findsOneWidget);
    expect(find.byType(SchermataPartita, skipOffstage: false), findsNothing);
    await _chiudi(t);
  });

  for (final (concluso, correzione) in [
    (true, false),
    (false, false),
    (false, true)
  ]) {
    testWidgets(
        'Stanza già a zero all’apertura, fine round $concluso, correzione $correzione: torna senza resa',
        (t) async {
      final fine = ValueNotifier(concluso);
      final tempo = ValueNotifier(0);
      addTearDown(fine.dispose);
      addTearDown(tempo.dispose);
      var rese = 0;
      await _apri(
          t,
          (g) => SchermataPartita(
              gioco: g,
              enigma: g.catalogo.base.first,
              modo: Modo.classic,
              fineRound: fine,
              secondiStanza: tempo,
              onFine: (_) => rese++));
      if (!concluso) {
        expect(find.byType(SchermataPartita), findsOneWidget);
        if (correzione) {
          tempo.value = 2;
          await t.pump(const Duration(seconds: 6));
          expect(find.byType(SchermataPartita), findsOneWidget);
          tempo.value = 0;
        }
        await t.pump(const Duration(seconds: 6));
      }
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Partenza'), findsOneWidget);
      expect(rese, 0);
      await _chiudi(t);
    });
  }

  testWidgets('Il premio richiesto dal vecchio profilo non finisce nel nuovo',
      (t) async {
    late Gioco g;
    var richieste = 0;
    final server = MockClient((req) async {
      if (!req.url.path.endsWith('/forziere-apri'))
        return http.Response('{}', 503);
      richieste++;
      g.account.token = 'nuovo';
      return http.Response(
          '{"ok":true,"indice":2,"gettoni":2,"saldo":{"monete":777}}', 200);
    });
    g = await _apri(t, (_) => const Scaffold(body: Text('Forziere')),
        server: server);
    g.account.token = 'primo';
    g.account.economiaAttiva = true;
    final p = g.progressi;
    final prima = (p.monete, p.gettoni, p.forziereGiorno);
    final ctx = t.element(find.text('Forziere'));
    await t.runAsync(
        () => apriForziere(ctx, g).timeout(const Duration(seconds: 3)));
    await t.pump();
    expect(richieste, 1);
    expect((p.monete, p.gettoni, p.forziereGiorno), prima);
    expect(find.byType(AlertDialog), findsNothing);
    await _chiudi(t);
  });

  testWidgets(
      'Ordina conserva record e premio dal quinto controllo e non li duplica su Avanti',
      (t) async {
    final g = await _apri(t, (g) => SchermataOrdina(gioco: g));
    final saldo = g.progressi.monete;
    // Garantiamo almeno un abbinamento a prescindere dal mescolamento.
    final lista =
        t.widget<ReorderableListView>(find.byType(ReorderableListView));
    final ctx = t.element(find.byType(ReorderableListView));
    final parole = List.generate(lista.itemCount,
        (i) => (lista.itemBuilder(ctx, i).key as ValueKey<String>).value);
    final titolo = t
        .widgetList<Text>(find.descendant(
            of: find.byType(ReorderableListView), matching: find.byType(Text)))
        .map((w) => w.data);
    final centro = g.catalogo.liberi
        .firstWhere((e) => titolo.contains(e.parola.toUpperCase()))
        .parola;
    double valore(String x) =>
        g.sasd.valuta(g.perParola(centro), x).percentuale ?? 0;
    final prima = parole.reduce((a, b) => valore(a) > valore(b) ? a : b);
    lista.onReorder!(parole.indexOf(prima), 0);
    await t.pump();
    for (var i = 1; i <= 5; i++) {
      await t.tap(find.text('Controlla'));
      await t.pump();
      if (i < 5) {
        expect(g.progressi.monete, saldo);
        await t.tap(find.text('Avanti'));
        await t.pump();
      }
    }
    final punti = g.progressi.recordMini['ordina']!;
    expect(punti, greaterThan(0));
    final totale = saldo + moneteMinigioco('ordina', punti);
    expect(g.progressi.monete, totale);
    await t.tap(find.text('Avanti'));
    await t.pump();
    expect(g.progressi.monete, totale);
    await _chiudi(t);
  });

  for (final indietro in [true, false]) {
    testWidgets(
        'Svela incassa una volta dopo la quinta immagine con ${indietro ? 'Indietro' : 'Fine'}',
        (t) async {
      final g = await _apri(t, (g) => SchermataSvela(gioco: g));
      final saldo = g.progressi.monete;
      for (var i = 1; i <= 5; i++) {
        final immagini = t
            .widgetList<Image>(find.byType(Image))
            .map((w) => w.image)
            .whereType<AssetImage>()
            .map((a) => a.assetName);
        final parola = immaginiSvela.entries
            .singleWhere((e) => immagini.contains(e.value))
            .key;
        final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
        parola.split('').forEach(tastiera.onLettera);
        tastiera.onInvio();
        await t.pump();
        expect(g.progressi.monete, saldo);
        if (i < 5) {
          await t.tap(find.text('Prossima immagine'));
          await t.pump();
        }
      }
      expect(find.text('Fine'), findsOneWidget);
      if (indietro) {
        await t.binding.handlePopRoute();
      } else {
        await t.tap(find.text('Fine'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        await t.tap(find.text('Chiudi'));
      }
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Partenza'), findsOneWidget);
      final punti = g.progressi.recordMini['svela']!;
      expect(punti, greaterThan(0));
      expect(g.progressi.monete, saldo + moneteMinigioco('svela', punti));
      await _chiudi(t);
    });
  }
}
