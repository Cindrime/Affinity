import 'package:affinity/schermate/partita.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

// Senza limite di 12 parole (Andrei, 25/12/2026): un indizio di circa 55 parole deve restare leggibile per intero.
String _lungo(int n) => 'Indizio $n: nel 1832 qualcuno ne ridisegnò due volte la meccanica, perché le dita arrivassero comode '
    'dappertutto e chi suonava in fondo alla sala si sentisse bene anche quando gli altri, più numerosi, facevano molto più rumore di lui, e nessuno in platea sapeva dire da dove arrivasse quel suono così sottile.';

void main() {
  setUpAll(() async {
    for (final (famiglia, file) in const [('AffinitySans', 'DMSans'), ('AffinitySerif', 'CormorantGaramond')]) {
      await (FontLoader(famiglia)..addFont(rootBundle.load('assets/caratteri/$file.ttf'))).load();
    }
  });
  for (final schermo in const [Size(320, 568), Size(375, 667), Size(393, 852)]) {
    for (final contro in [false, true]) {
      testWidgets('Indizi lunghi interi su ${schermo.width.toInt()}x${schermo.height.toInt()}${contro ? ' contro un avversario' : ''}', (tester) async {
        tester.view.physicalSize = schermo;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final g = await preparaGioco(tester);
        final e = Enigma(id: 'aehtra-9950', parola: 'flauto', indizi: [for (var i = 1; i <= 5; i++) _lungo(i)], portata: 'internazionale');
        Partita? partita;
        await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataPartita(
          gioco: g, enigma: e, modo: Modo.classic, classica: true, onMossa: (p) => partita = p,
          sopra: contro ? const SizedBox(height: 110, child: Text('AVVERSARIO')) : null)));
        tester.widget<Tastiera>(find.byType(Tastiera)).onDettata!('vetro');
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(partita?.tentativi, anyOf(isNull, hasLength(1)));

        final testo = find.text(_lungo(1));
        expect(testo, findsOneWidget);
        await tester.ensureVisible(testo);
        await tester.pump(const Duration(milliseconds: 400));
        final r = tester.getRect(testo), tastiera = tester.getRect(find.byType(Tastiera));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(tastiera.top), reason: 'mai sotto la tastiera');
        // il campo dove si scrive resta sullo schermo
        expect(tester.getRect(find.text('Invia')).bottom, lessThanOrEqualTo(schermo.height));
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 2));
      });
    }
  }
}
