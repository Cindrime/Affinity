import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/sblocco_classica.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/orbi.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

Future<Gioco> _prepara(WidgetTester t) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  return preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));
}

Future<void> _tocca(WidgetTester t, Finder scelta) async {
  await t.tap(scelta);
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> _attendi(WidgetTester t, Finder destinazione) async {
  for (var i = 0; i < 50 && destinazione.evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 12)));
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.pump(const Duration(milliseconds: 500));
  expect(destinazione, findsOneWidget);
}

Future<void> _chiudi(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 2));
}

void main() {
  testWidgets('Solo: la resa propone Riprova e non salta una tappa', (t) async {
    final g = await _prepara(t);
    final primo = g.prossimoSolo!;
    await t.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataHome(gioco: g)));
    await _tocca(t, find.byType(OrbGioca));
    expect(find.text('Salta'), findsNothing);
    await _tocca(t, find.text('Rivela'));
    await _tocca(t, find.descendant(of: find.byType(AlertDialog), matching: find.text('Rivela')));
    await _attendi(t, find.text('Riprova'));
    expect(find.text('Prossimo enigma'), findsNothing);
    await _tocca(t, find.text('Riprova'));
    await t.pump(const Duration(milliseconds: 600));
    expect(t.widget<SchermataPartita>(find.byType(SchermataPartita)).enigma.id, primo.id);
    expect(g.soloRisolti, 0);
    await _chiudi(t);
  });

  for (final risolti in [0, 9, 10]) {
    testWidgets('Rivincita dopo $risolti risolti: avanza solo sul corrente, senza premi', (t) async {
      final g = await _prepara(t);
      for (final id in g.catalogo.solo.take(risolti)) {
        final e = g.catalogo.perId(id)!;
        await g.risoltoInSolo(e, e.parola);
      }
      final e = g.prossimoSolo ?? g.catalogo.perId(g.catalogo.solo.first)!;
      await g.prefs.setStringList(g.chiaveRivincitaSolo, [e.id, 'casa', '20', '2020-01-01']);
      await t.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataHome(gioco: g)));
      await _tocca(t, find.byKey(const ValueKey('home-oggi')));
      await _tocca(t, find.text('Riprendi il tuo enigma'));
      final partita = t.widget<SchermataPartita>(find.byType(SchermataPartita));
      expect(partita.percorsoSolo, risolti < 10);
      expect(partita.pistaAllenamento?.parola, 'casa');
      expect(find.text('Salta'), findsNothing);
      t.widget<Tastiera>(find.byType(Tastiera)).onDettata!(e.parola);
      await _attendi(t, risolti == 9 ? find.byType(SbloccoClassica) : find.text(risolti == 10 ? 'Continua' : 'Prossimo enigma'));
      expect(g.soloRisolti, risolti == 0 ? 1 : 10);
      expect(g.prefs.containsKey(g.chiaveRivincitaSolo), isFalse);
      expect(g.progressi.partite, 0);
      if (risolti == 0) {
        await _tocca(t, find.text('Prossimo enigma'));
        await t.pump(const Duration(milliseconds: 600));
        final prossimo = t.widget<SchermataPartita>(find.byType(SchermataPartita));
        expect(prossimo.enigma.id, g.catalogo.solo[1]);
        expect(prossimo.pistaAllenamento, isNull);
      }
      await _chiudi(t);
    });
  }

  testWidgets('Solo normale: la prenotazione sparisce soltanto risolvendo il suo enigma', (t) async {
    final g = await _prepara(t);
    final primo = g.prossimoSolo!;
    final secondo = g.catalogo.perId(g.catalogo.solo[1])!;
    await g.prefs.setStringList(g.chiaveRivincitaSolo, [secondo.id, 'casa', '20', '2020-01-01']);
    await g.risoltoInSolo(secondo, secondo.parola);
    expect(g.soloRisolti, 0);
    await g.risoltoInSolo(primo, primo.parola);
    expect(g.prefs.containsKey(g.chiaveRivincitaSolo), isTrue);
    await g.risoltoInSolo(secondo, secondo.parola);
    expect(g.prefs.containsKey(g.chiaveRivincitaSolo), isFalse);
    expect(g.soloRisolti, 2);
  });
}
