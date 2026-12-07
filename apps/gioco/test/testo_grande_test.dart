import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Testo grande dell'iPhone e lingue con parole lunghe: niente parole spezzate a metà.
void main() {
  Widget stretto(Widget figlio, {double larghezza = 80, double scala = 1.35}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scala)),
          child: Center(child: SizedBox(width: larghezza, child: figlio)),
        ),
      );

  testWidgets('una parola lunga si rimpicciolisce invece di andare a capo', (tester) async {
    await tester.pumpWidget(stretto(const ParoleIntere('Wochenpunkte', stile: TextStyle(fontSize: 11.5))));
    final testo = tester.widget<Text>(find.text('Wochenpunkte'));
    expect(testo.style!.fontSize, lessThan(11.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('le parole corte restano della misura scelta', (tester) async {
    await tester.pumpWidget(stretto(const ParoleIntere('punti stagione', stile: TextStyle(fontSize: 11.5)), larghezza: 200));
    expect(tester.widget<Text>(find.text('punti stagione')).style!.fontSize, 11.5);
  });

  testWidgets('i pulsanti tengono la scritta su una riga', (tester) async {
    await tester.pumpWidget(stretto(PulsanteOro('Konto erstellen oder anmelden', onTap: () {}), larghezza: 200));
    expect(tester.takeException(), isNull);
    final riga = tester.getRect(find.text('Konto erstellen oder anmelden'));
    expect(riga.width, lessThanOrEqualTo(200));
    await tester.pumpWidget(stretto(PulsanteScuro(icona: Icons.skip_next_outlined, testo: 'Überspringen', onTap: () {}), larghezza: 70));
    expect(tester.takeException(), isNull);
  });
}
