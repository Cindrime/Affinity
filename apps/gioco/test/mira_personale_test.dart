import 'package:affinity/servizi/effetti.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/mira_personale.dart';
import 'package:affinity/widget/mira_fine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> esito(String id,
        {int t = 5, int i = 2, bool vinta = true, String? mira}) =>
    {
      'libera': true,
      'm': 'classic',
      'id': id,
      't': t,
      'i': i,
      'r': vinta,
      'l': 'it',
      if (mira != null) 'mira': mira
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Cinque battute basate su esiti reali e confrontabili', () {
    final prima = esito('a'), persa = esito('a', vinta: false);
    BattutaMira? scegli(List<Map<String, dynamic>> l) =>
        BattutaMira.scegli(l, 'it');
    expect(scegli([prima, persa]), BattutaMira.ritorno);
    expect(scegli([esito('b', i: 1), prima]), BattutaMira.indizio);
    expect(scegli([esito('b', t: 3), prima]), BattutaMira.tentativi);
    expect(scegli([esito('c'), esito('b', vinta: false), persa]),
        BattutaMira.svolta);
    expect(scegli([esito('b', vinta: false), persa]), BattutaMira.rileggi);
    expect(scegli([esito('b', t: 4), prima]), isNull);
    expect(scegli([esito('b', t: 2, i: 3), prima]), isNull);
    expect(scegli([esito('b', t: 2)..['ripasso'] = true, prima]), isNull);
  });
  test('Niente confronti tra lingue o competizioni, niente ripetizioni', () {
    final ora = esito('a', i: 1);
    for (final r in [
      esito('b')..['l'] = 'de',
      esito('b')..remove('libera'),
      esito('b')..['m'] = 'daily',
      esito('b', t: 0),
      esito('b', mira: 'svolta')
    ]) {
      expect(BattutaMira.scegli([ora, r], 'it'), isNull);
    }
    expect(
        BattutaMira.scegli(
            [ora, esito('b'), esito('c'), esito('d', mira: 'indizio')], 'it'),
        isNull);
    expect(
        BattutaMira.scegli(
            [ora, esito('b'), esito('c'), esito('d', mira: 'svolta')], 'it'),
        BattutaMira.indizio);
  });
  testWidgets(
      'Episodi audio locali solo in italiano, leggibili anche senza suono',
      (t) async {
    final lingua = Lingua.codice.value, suono = Effetti.suoni;
    addTearDown(() {
      Effetti.suoni = suono;
      Lingua.codice.value = lingua;
      t.view.reset();
    });
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    for (final b in BattutaMira.values) {
      expect((await rootBundle.load('assets/${b.file}')).lengthInBytes,
          greaterThan(9000));
      for (final scenario in [('it', true), ('it', false), ('de', true)]) {
        Lingua.codice.value = scenario.$1;
        Effetti.suoni = scenario.$2;
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: MediaQuery(
                    data: const MediaQueryData(
                        textScaler: TextScaler.linear(1.5)),
                    child: MiraFine(b)))));
        await t.pump();
        expect(find.textContaining('Mira · '), findsOneWidget);
        expect(find.byType(IconButton),
            scenario == ('it', true) ? findsOneWidget : findsNothing);
        expect(t.takeException(), isNull);
      }
    }
  });
}
