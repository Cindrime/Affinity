import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget barra(
    String modo, {
    int round = 1,
    bool finito = false,
    double scala = 1,
  }) => MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scala)),
        child: SizedBox(
          width: 312,
          child: BarraStanza(
            round: 1,
            stanza: {
              'modo': modo,
              'round': round,
              'finito': finito,
              'giocatori': [
                for (var i = 0; i < (modo == '2v2' ? 4 : 10); i++)
                  {
                    'nick': 'ospite_con_nome_lungo_$i',
                    'io': i == 0,
                    'squadra': i.isEven ? 'A' : 'B',
                    'best': i * 10,
                    'risolta': i == 3,
                  },
              ],
            },
          ),
        ),
      ),
    ),
  );

  testWidgets('2v2: compagno separato e percentuali leggibili', (tester) async {
    await tester.pumpWidget(barra('2v2'));
    expect(find.text("${tr('Compagno')} · A"), findsOneWidget);
    expect(find.text('ospite_con_nome_lungo_0'), findsNothing);
    expect(find.text(formattaPct(20)), findsOneWidget);
    expect(find.text('✓'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('ospite_con_nome_lungo_2')).dy,
      lessThan(tester.getTopLeft(find.text('ospite_con_nome_lungo_1')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Battaglia: nove rivali scorribili con testo ingrandito', (
    tester,
  ) async {
    await tester.pumpWidget(barra('battaglia', scala: 1.6));
    expect(find.byType(Tooltip), findsNWidgets(9));
    await tester.ensureVisible(find.text('ospite_con_nome_lungo_9'));
    await tester.pumpAndSettle();
    expect(find.text(formattaPct(90)).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Cambio round e fine stanza senza dialoghi o percentuali del round successivo',
    (tester) async {
      for (final fine in [false, true]) {
        await tester.pumpWidget(
          barra('2v2', round: fine ? 1 : 2, finito: fine),
        );
        expect(find.text(tr('Classifica')), findsOneWidget);
        expect(find.text(formattaPct(20)), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
      }
    },
  );
}
