// «Prossimo enigma» a fine partita (13/12/2026, build 682): dalla scheda Modalità › Classica il tasto
// faceva uscire invece di aprire l'enigma dopo. Qui si gioca davvero: tocco sulla carta, parola scritta
// con i tasti, fine partita, «Prossimo enigma» → deve esserci una nuova partita con un altro enigma.
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/modalita_hub.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/mira_personale.dart';
import 'package:affinity/widget/mira_fine.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

Future<void> _attendi(WidgetTester tester, {int volte = 30}) async {
  for (var i = 0; i < volte; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrive la parola con i tasti a schermo e la invia.
Future<void> _risolvi(WidgetTester tester, String parola) async {
  for (final lettera in parola.split('')) {
    final base = senzaAccenti(lettera);
    if (lettera == base) {
      await tester.tap(find.text(lettera).last);
    } else {
      // Anche «caffè» fa parte della rosa casuale della Classica.
      final dito = await tester.startGesture(tester.getCenter(find.text(base).last));
      await tester.pump(const Duration(milliseconds: 450));
      await dito.moveTo(tester.getCenter(find.text(lettera).last));
      await tester.pump();
      await dito.up();
    }
    await tester.pump();
  }
  await tester.tap(find.text('Invia'));
  await tester.pump();
}

void main() {
  for (final attiva in [true, false]) {
    testWidgets('Classica libera · Mira riconosce il primo indizio, attiva $attiva', (tester) async {
      tester.view.physicalSize = const Size(390, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final g = await preparaGioco(tester, server: MockClient((req) async => http.Response('{}', 200)));
      AspettoRemoto.imposta(regole: {'funzioni.mira_personale': attiva});
      addTearDown(() => AspettoRemoto.imposta());
      g.progressi.storico = [
        {'id': 'precedente', 'p': 'simulazione', 'r': true, 'i': 3, 't': 4, 's': 30,
          'm': 'classic', 'l': 'it', 'libera': true, 'q': '2026-12-03T11:00', 'b': 100},
      ];
      await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataModalita(gioco: g)));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Classica'));
      await _attendi(tester, volte: 10);
      final corrente = tester.widget<SchermataPartita>(find.byType(SchermataPartita));
      expect(corrente.libera, isTrue);
      await _risolvi(tester, corrente.enigma.parola);
      await _attendi(tester, volte: 40);
      expect(find.text('Prossimo enigma'), findsOneWidget);
      expect(g.progressi.storico.first['mira'], attiva ? 'indizio' : null);
      expect(find.byType(MiraFine), attiva ? findsOneWidget : findsNothing);
      if (attiva) {
        expect(tester.widget<MiraFine>(find.byType(MiraFine)).battuta, BattutaMira.indizio);
        expect(find.textContaining(BattutaMira.indizio.testo), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('Modalità › Classica: «Prossimo enigma» apre un altro enigma e non esce', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final g = await preparaGioco(tester, server: MockClient((req) async => http.Response('{}', 200)));
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataModalita(gioco: g)));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Classica'));
    await _attendi(tester, volte: 10);

    final prima = tester.widget<SchermataPartita>(find.byType(SchermataPartita)).enigma;
    expect(prima.parola.contains(' '), isFalse);
    await _risolvi(tester, prima.parola);
    await _attendi(tester, volte: 40);
    expect(find.text('Prossimo enigma'), findsOneWidget, reason: 'fine partita della Classica');

    await tester.ensureVisible(find.text('Prossimo enigma'));
    await tester.tap(find.text('Prossimo enigma'));
    await _attendi(tester, volte: 20);

    expect(find.byType(SchermataPartita), findsOneWidget, reason: 'dopo «Prossimo enigma» si resta a giocare');
    final dopo = tester.widget<SchermataPartita>(find.byType(SchermataPartita)).enigma;
    expect(dopo.id, isNot(prima.id));
    expect(g.progressi.risolti, contains(prima.id));
    expect(g.progressi.storico.first['libera'], isTrue);
    expect(g.progressi.storico.first['l'], prima.lingua);
    expect(tester.widget<SchermataPartita>(find.byType(SchermataPartita)).libera, isTrue);
  });

  testWidgets('Partita singola (Loki, Enigma della settimana…): niente «Prossimo enigma» che esce, solo «Continua»', (tester) async {
    final g = await preparaGioco(tester);
    final e = g.catalogo.base.first;
    final partita = Partita(e, g.sasd)..prova(e.parola);
    bool? esito;
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: Builder(
      builder: (context) => TextButton(
        onPressed: () async => esito = await mostraFineGioco(context, partita, g, const Ricompensa(), unoSolo: true),
        child: const Text('Apri risultato')),
    )));
    await tester.tap(find.text('Apri risultato'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Prossimo enigma'), findsNothing);
    expect(find.text('Home'), findsNothing);
    await tester.tap(find.text('Continua'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(esito, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
  });
}
