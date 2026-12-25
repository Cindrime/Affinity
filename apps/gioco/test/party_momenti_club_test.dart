import 'package:affinity/schermate/party.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/osservatorio_club.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

ImpostazioniParty serata() => ImpostazioniParty()
  ..giocatori = [
    GiocatoreParty('Ada', 'bardo'),
    GiocatoreParty('Nina', 'bardo'),
    GiocatoreParty('Nico', 'bardo'),
  ];

void main() {
  test('Solo episodi avvenuti, nessun cambio al vertice in parità o a squadre',
      () {
    final imp = serata(), g = imp.giocatori, m = imp.momenti;
    m.apriRound(imp, 1);
    m.telepatia({g[0]: 'pane', g[1]: 'sale', g[2]: 'vino'});
    g[1].punti = 20;
    m.chiudiRound(imp);
    m.apriRound(imp, 2);
    g[0].punti = 20;
    m.chiudiRound(imp);
    expect(m.scene, isEmpty);
    m.apriRound(imp, 3);
    g[2].punti = 30;
    m.chiudiRound(imp);
    expect(m.scene.single.sorpresa, 'Nico');
    expect(m.scene.single.testo, contains('3°'));
    imp.squadre = true;
    m.apriRound(imp, 4);
    g[0].punti = 100;
    m.chiudiRound(imp);
    expect(m.scene, hasLength(1));
    m.apriRound(imp, 5);
    m.tentativo(g[1], 99.99, false, primo: false);
    m.chiudiRound(imp);
    m.apriRound(imp, 6);
    m.impostore(g[2]);
    m.chiudiRound(imp);
    expect(m.scene[1].sorpresa, '99,99%');
    expect(m.scene[2].titolo, 'Sotto copertura');
    expect(serata().momenti.scene, isEmpty);
  });

  testWidgets('Tempi, uscita immediata e nessun timer dopo il podio',
      (t) async {
    GraficaVfx.qualita.value = QualitaVfx.standard;
    int chiusure = 0;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FinaleParty(scene: const [
      MomentoParty('A', 'testo', 'uno', 1),
      MomentoParty('B', 'testo', 'due', 2),
      MomentoParty('C', 'testo', 'tre', 3),
    ], podio: () => chiusure++))));
    expect(find.text('uno'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 4700));
    expect(find.text('due'), findsOneWidget);
    await t.tap(find.text('Vai al podio'));
    await t.pump(const Duration(seconds: 10));
    expect(chiusure, 1);
    expect(find.text('tre'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  for (final lingua in ['it', 'en', 'fr', 'pt', 'de', 'es']) {
    testWidgets('Finale e osservatorio leggibili a 320 e 430, $lingua',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      addTearDown(() => Lingua.codice.value = 'it');
      await t.runAsync(() => Lingua.scegli(lingua));
      if (lingua != 'it') {
        expect(tr('Momenti della serata'), isNot('Momenti della serata'));
        expect(tr('Osservatorio del club'), isNot('Osservatorio del club'));
      }
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 568);
      t.platformDispatcher.textScaleFactorTestValue = 1.4;
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final imp = serata(), g = imp.giocatori, m = imp.momenti;
      m.apriRound(imp, 1);
      m.telepatia({g[0]: 'pizza', g[1]: 'pizza', g[2]: 'tergicristallo'});
      m.chiudiRound(imp);
      m.apriRound(imp, 2);
      m.telepatia({g[0]: 'luna', g[1]: 'luna', g[2]: 'luna'});
      m.chiudiRound(imp);
      expect(m.scene.first.testo, contains('Nico'));
      expect(m.scene.first.testo, contains('pizza'));
      expect(m.scene, hasLength(2));
      await t.pumpWidget(MaterialApp(
          home: Scaffold(body: FinaleParty(scene: m.scene, podio: () {}))));
      await t.pump(const Duration(seconds: 11));
      expect(find.textContaining('tergicristallo'), findsOneWidget);
      final avanti = find.text(tr('Prossimo momento'));
      await t.ensureVisible(avanti);
      await t.tap(avanti);
      await t.pumpAndSettle();
      expect(find.textContaining('luna'), findsOneWidget);
      for (final taglia in [const Size(320, 568), const Size(430, 932)]) {
        t.view.physicalSize = taglia;
        for (var livello = 0; livello < 5; livello++) {
          await t.pumpWidget(MaterialApp(
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: Column(children: [
            OsservatorioClub(dati: {
              'livello': livello,
              'contributi': [0, 4, 15, 50, 154][livello],
              'prossima': [4, 15, 50, 150, null][livello],
              'collezione': {'Lira': 3, 'Delfino': 1, 'Cigno': 2, 'Corona': 3},
            }),
            for (final nome in ['Lira', 'Delfino', 'Cigno', 'Corona'])
              FiguraClub(nome: nome, giorni: livello + 1),
          ])))));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
        await t.tap(find.text(tr('Osservatorio del club')));
        await t.pumpAndSettle();
        expect(find.textContaining('×3'), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      }
    });
  }
}
