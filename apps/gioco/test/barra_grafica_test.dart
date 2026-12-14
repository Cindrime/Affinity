import 'package:flutter/services.dart';
import 'package:affinity/widget/barra_grafica.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final cinque in [false, true]) {
    testWidgets('Tocchi, selezione, conteggi e area sicura con centro $cinque', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      int scelta = -1;
      late double spazio;
      await t.pumpWidget(MaterialApp(home: MediaQuery(
        data: const MediaQueryData(size: Size(320, 568), padding: EdgeInsets.only(bottom: 34)),
        child: Scaffold(bottomNavigationBar: Builder(builder: (context) {
          spazio = BarraInferiore.altezza(context, cinque: cinque);
          return BarraInferiore(
            centro: cinque ? InkWell(key: const Key('centro'), onTap: () => scelta = 4,
              child: const ColoredBox(color: Colors.white, child: SizedBox.expand())) : null,
            voci: [for (var i = 0; i < 4; i++) VoceBarra(
              titolo: 'Voce $i', attiva: i == 1, conteggio: i == 3 ? 123 : 0,
              icona: 'assets/grafica/icone/I1.png', iconaAttiva: 'assets/grafica/icone/I2.png',
              onTap: () => scelta = i)],
          );
        })),
      )));
      expect(t.getSize(find.byType(BarraInferiore)).height, closeTo(spazio, .01));
      expect(find.text('99+'), findsOneWidget);
      for (final indice in [0, 1, if (cinque) 4, 2, 3]) {
        scelta = -1;
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.pump();
        expect(scelta, indice);
      }
      for (var i = 0; i < 4; i++) {
        final voce = find.bySemanticsLabel('Voce $i');
        final r = t.getRect(voce);
        expect(r.width, greaterThanOrEqualTo(44));
        expect(r.height, greaterThanOrEqualTo(44));
        expect(r.bottom, lessThanOrEqualTo(534));
        final nodo = t.getSemantics(voce);
        expect(nodo.flagsCollection.isSelected.name, i == 1 ? 'isTrue' : 'isFalse');
        if (i == 3) expect(nodo.value, '123');
        await t.tapAt(r.topLeft + const Offset(2, 2));
        expect(scelta, i);
      }
      if (cinque) {
        final centro = find.byKey(const Key('centro'));
        expect(t.getSize(centro).shortestSide, greaterThanOrEqualTo(44));
        await t.tap(centro);
        expect(scelta, 4);
      }
    });
  }
}
