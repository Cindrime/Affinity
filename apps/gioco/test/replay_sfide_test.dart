import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/pista_duello.dart';
import 'package:affinity/widget/replay_coppia.dart';
import 'package:affinity/widget/replay_sfide.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const duello = {
  'vincitore': 'Vega',
  'replay': [
    [1500, 0, 7300],
    [3500, 7300, 7300],
    [3500, 8100, 7300],
    [6900, 10000, 7300],
  ],
};

void main() {
  test('La scia ignora pareggi intermedi e non ricostruisce un duello mancante',
      () {
    final passi = passiDuello(duello);
    expect(passi.map((e) => e.sorpasso), [false, false, false, true, false]);
    for (final m in [
      {...duello, 'vincitore': ''},
      {...duello, 'annullato': true},
      {'vincitore': 'Vega'},
      for (final valori in [
        [
          [3, 10, 0],
          [1, 23, 0]
        ],
        [
          [3, 10, 0],
          [4, 8, 0]
        ],
        [
          [1, 0, 1],
          [3, 0, 10001]
        ],
        [
          [1, 2, 0],
          [3, 3, 0, 'testo']
        ],
        [
          [1, 2, 0],
          [3, 2, 0]
        ],
        [
          [1, 10000, 0],
          [3, 10000, 5]
        ],
      ])
        {...duello, 'replay': valori},
    ]) {
      expect(passiDuello(m), isEmpty);
    }
  });

  for (final eco in [true, false]) {
    testWidgets('Due scie, riproduzione e passi manuali · eco $eco', (t) async {
      final prima = GraficaVfx.qualita.value;
      GraficaVfx.qualita.value = eco
          ? QualitaVfx.eco
          : QualitaVfx.values.firstWhere((q) => q != QualitaVfx.eco);
      addTearDown(() => GraficaVfx.qualita.value = prima);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = eco ? const Size(320, 568) : const Size(430, 932);
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
          theme: temaAffinity,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(eco ? 1.4 : 1)),
              child: child!),
          home: const Scaffold(body: ReplayDuello(stato: duello))));
      await t.tap(find.text('Rivedi il duello'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
      if (!eco) {
        expect(find.text(formattaPct(73)), findsOneWidget);
        await t.tap(find.byTooltip('Pausa'));
        await t.pumpAndSettle();
        expect(find.text(formattaPct(0)), findsOneWidget);
        await t.tap(find.byTooltip('Riproduci'));
      }
      await t.pumpAndSettle();
      expect(find.text('Vittoria in rimonta'), findsOneWidget);
      expect(find.byTooltip('Riproduci'), eco ? findsNothing : findsOneWidget);
      await t.tap(find.byTooltip('Indietro'));
      await t.pumpAndSettle();
      expect(find.text('Hai superato il rivale'), findsOneWidget);
      expect(find.text(formattaPct(81)), findsOneWidget);
      await t.tap(find.byTooltip('Chiudi'));
      await t.pumpAndSettle();
      expect(find.text('Le due scie'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
      'Rimonta, sorpasso e sfida ravvicinata non si duplicano al polling',
      (t) async {
    Future<void> mostra(double io, double altro) => t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 260,
                child: PistaDuello(mio: io, altro: altro, rivale: 'Lyra')))));
    await mostra(30, 80);
    await mostra(60, 80);
    expect(find.text('In rimonta'), findsOneWidget);
    await mostra(80, 80);
    expect(find.text('Testa a testa'), findsOneWidget);
    await mostra(82, 80);
    await mostra(82, 80);
    expect(find.text('Sorpasso'), findsOneWidget);
    await mostra(84, 80);
    expect(find.text('Sorpasso'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      '2v2, svolta dopo il pareggio e somma esatta dei contributi della squadra B',
      (t) async {
    final esiti = [
      for (final (i, a) in [122, 208, 190, 31].indexed)
        <String, dynamic>{
          'round': i,
          'A': a,
          'B': 200,
          'vince': a < 200 ? 'B' : 'A',
          'righe': [
            {'nick': 'Vega', 'squadra': 'B', 'contributo': 100.4},
            {'nick': 'Lyra', 'squadra': 'B', 'contributo': 99.3},
          ]
        },
    ];
    Future<void> mostra() => t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
                width: 270,
                child: SvoltaCoppia(
                    esiti: esiti, squadra: 'B', mioNick: 'Vega')))));
    await mostra();
    expect(find.text('La svolta · enigma 3'), findsOneWidget);
    expect(find.textContaining('190'), findsOneWidget);
    expect(find.text('100,40'), findsOneWidget);
    expect(find.text('99,30'), findsOneWidget);
    expect(find.textContaining('entrambi'), findsOneWidget);
    esiti.removeRange(2, 4);
    await mostra();
    expect(find.text('La vostra intesa · enigma 1'), findsOneWidget);
    esiti.first['righe'] = [];
    await mostra();
    expect(find.byType(Pannello), findsNothing);
    expect(t.takeException(), isNull);
  });
}
