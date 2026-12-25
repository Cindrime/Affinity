import 'package:affinity/widget/costellazione_tentativi.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/costellazione_personale.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/widget/figure_celesti.dart';
import 'package:affinity/widget/prologo_solo.dart';
import 'package:affinity/widget/sfera_evolutiva.dart';
import 'package:affinity/widget/vittorie_astrali.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';

import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AspettoRemoto.imposta());

  test('Le incisioni sono distinte e restano nel campo di disegno', () {
    expect(figureAstrali.length, 25);
    expect(figureAstrali.values.map((f) => f.disegno).toSet().length, 25);
    for (final f in [...figureAstrali.values, stellaPolare]) {
      for (final tratto in f.tratti) {
        expect(tratto.length, greaterThan(1));
        for (final punto in tratto) {
          expect(punto.dx, inInclusiveRange(0, 100), reason: f.nome);
          expect(punto.dy, inInclusiveRange(0, 70), reason: f.nome);
        }
      }
    }
    for (final lingua in Enigma.lingueGioco.skip(1)) {
      final m =
          jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync())
              as Map;
      for (final testo in [
        ...figureAstrali.values.map((f) => f.nome),
        stellaPolare.nome,
        ...titoliIncontro.values,
        ...storieIncontro.values,
        ...capitoliSolo.values
      ]) {
        expect(m[testo], isNotEmpty, reason: '$lingua · $testo');
      }
    }
  });

  test(
      'Le stelle non cambiano con l’ordine delle vittorie. Oltre 32 nessuna parola viene esclusa',
      () {
    final lista = List.generate(
        75, (i) => Enigma(id: 'e$i', parola: 'parola$i', indizi: const []));
    final risolti = lista.map((e) => e.id).toSet();
    for (final tema in [...figureAstrali.keys, 'nuovo tema']) {
      final pagine = pagineAstrali(tema, lista, risolti);
      expect(pagine.map((p) => p.enigmi.length), [32, 32, 11]);
      expect(pagine.every((p) => p.completa), isTrue);
      for (final p in pagine) {
        expect(p.punti.toSet(), hasLength(p.enigmi.length));
        expect(
            TavolaAstrale(tema, p.enigmi.reversed.toList(), {}).punti.reversed,
            p.punti);
      }
    }
  });

  test(
      'Le imprese richiedono una vittoria. Record solo con precedenti confrontabili',
      () {
    final p = Partita(const Enigma(id: 'f', parola: 'faro', indizi: ['luce']),
        Sasd.daDati(vocabolario: 'faro', vettori: Uint8List(4)));
    expect(impresaDi(p, [], restano: 1), isNull);
    p.prova('faro');
    expect(impresaDi(p, []), Impresa.cometa);
    expect(impresaDi(p, [], restano: 1), Impresa.ultimoSecondo);
    final corrente = {'id': 'f', 'm': 'classic', 'r': true, 's': 6};
    expect(
        impresaDi(p, [
          corrente,
          {...corrente, 's': 8}
        ]),
        Impresa.record);
    expect(
        impresaDi(p, [
          corrente,
          {...corrente, 's': 8, 'm': 'daily'}
        ]),
        Impresa.cometa);
    p.tentativi.insert(0, const Tentativo('ghiaccio', 4, 1));
    expect(impresaDi(p, []), Impresa.eclissi);
    p.tentativi
        .insertAll(1, List.generate(6, (i) => Tentativo('t$i', 15, i + 2)));
    expect(impresaDi(p, []), Impresa.rinascita);
    expect([0, 24, 25, 100, 250, 500, 999, 1000].map(SferaEvolutiva.livello),
        [0, 0, 1, 2, 3, 4, 4, 5]);
  });

  testWidgets('La rotta usa tutte le mosse senza cambiarne il valore',
      (t) async {
    const mosse = [
      Tentativo('mare', 8, 1),
      Tentativo('scoglio', 14, 2),
      Tentativo('vela', 7, 3),
      Tentativo('porto', 63, 4),
      Tentativo('faro', 100, 5),
    ];
    await t.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 280, child: CostellazioneFinale(tentativi: mosse)))));
    await t.pumpAndSettle();
    final rotta = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<RottaTentativi>()
        .single;
    expect(rotta.tentativi, mosse);
    expect(rotta.tappe, [mosse[0], mosse[3], mosse[4]]);
    expect(RottaTentativi.quota(mosse[4]),
        lessThan(RottaTentativi.quota(mosse[0])));
    expect(RottaTentativi.quota(mosse[2]),
        greaterThan(RottaTentativi.quota(mosse[1])));
  });

  testWidgets(
      'Un ritiro o lo spegnimento della grafica non cancella le vittorie',
      (tester) async {
    final g = await preparaGioco(tester);
    final per = tavoleAttive(g);
    expect(per.keys, containsAll(figureAstrali.keys));
    final e = per[cielo]!.first;
    g.progressi.risolti.add(e.id);
    g.catalogoFermi.add(e.id);
    expect(tavoleAttive(g)[cielo]!.map((e) => e.id), isNot(contains(e.id)));
    expect(g.progressi.risolti, contains(e.id));
    g.catalogoFermi.remove(e.id);
    expect(tavoleAttive(g)[cielo]!.map((e) => e.id), contains(e.id));
    AspettoRemoto.imposta(regole: {'funzioni.atlante_illustrato': false});
    await tester
        .pumpWidget(MaterialApp(home: SchermataCostellazioni(gioco: g)));
    await tester.pump();
    expect(find.byType(QuadroAstrale), findsNothing);
    expect(g.progressi.risolti, contains(e.id));
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in const [Size(320, 568), Size(430, 932)]) {
    testWidgets(
        'Percorso, dettaglio e diario ${size.width} con animazioni ridotte',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final g = await preparaGioco(tester);
      Future<void> mostra(Widget w) async {
        await tester.pumpWidget(MaterialApp(
            builder: (_, child) => MediaQuery(
                data: MediaQueryData(size: size, disableAnimations: true),
                child: child!),
            home: w));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
      }

      final solo = g.catalogo.solo.map((id) => g.catalogo.perId(id)!).toList();
      expect(solo.map((e) => e.parolaItaliana), capitoliSolo.keys);
      for (final lingua in Enigma.lingueGioco) {
        expect(solo.map((e) => e.inLingua(lingua).parolaItaliana),
            capitoliSolo.keys);
      }
      for (int i = 1; i <= solo.length; i++) {
        final e = solo[i - 1];
        await g.risoltoInSolo(e, e.parola);
        expect(g.soloRisolti, i);
        await mostra(Scaffold(body: PrologoSolo.da(g)));
        expect(find.text(capitoliSolo[e.parolaItaliana]!), findsOneWidget);
        if (i < solo.length)
          expect(
              find.text(capitoliSolo[solo.last.parolaItaliana]!), findsNothing);
      }
      final per = tavoleAttive(g);
      final elenco = per[cielo]!;
      final candela = elenco.firstWhere((e) => e.parolaItaliana == 'candela');
      g.progressi.risolti.add(candela.id);
      await mostra(SchermataCostellazioni(gioco: g));
      esploraFigura(
          tester.element(find.byType(SchermataCostellazioni)), g, cielo, elenco,
          ultima: candela.id);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(candela.parola), findsWidgets);
      expect(find.text(elenco.firstWhere((e) => e.id != candela.id).parola),
          findsNothing);
      await tester.drag(find.byType(ListView).last, const Offset(0, -195));
      await tester.pumpAndSettle();
      expect(find.byType(ChoiceChip), findsOneWidget);
      await tester.tap(find.byTooltip('Chiudi'));
      await tester.pumpAndSettle();
      g.progressi.risolti.addAll(per.values.expand((e) => e).map((e) => e.id));
      expect(incontriVinti(g, per), legamiCelesti);
      await mostra(CostellazionePersonale(gioco: g));
      await tester.tap(find.byTooltip('La prima costellazione'));
      await tester.pumpAndSettle();
      expect(find.text(solo.last.parola), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text(solo[solo.length - 2].parola), findsOneWidget);
      await tester.tap(find.byTooltip('Chiudi'));
      await tester.pumpAndSettle();
      expect(find.byType(IncontroCeleste), findsWidgets);
      await tester.tap(find.byType(IncontroCeleste).first);
      await tester.pumpAndSettle();
      expect(find.text(storieIncontro[cielo]!), findsOneWidget);
      await tester.tap(find.text('Chiudi'));
      await tester.pumpAndSettle();
      await mostra(const Scaffold(
          body: SizedBox.square(
              dimension: 255,
              child: SferaEvolutiva(1000, [cielo, viaggi, musica]))));
      for (final tipo in Impresa.values) {
        await mostra(
            Scaffold(body: SizedBox.expand(child: GestoVittoria(tipo))));
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}
