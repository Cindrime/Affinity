import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/widget/mondi_vivi.dart';
import 'package:affinity/widget/figure_celesti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets(
      'Avventura, il paesaggio rispetta le tappe reali e lascia il sentiero utilizzabile',
      (t) async {
    await apriVista(t, 'it', (g) {
      final mondo = mondiAvventura(g).first;
      for (final id in mondo.tappe.take(3)) {
        g.progressi.avventura[id] = 2;
      }
      return SchermataAvventura(gioco: g);
    }, (_) async => http.Response('{}', 503));
    final lago = t.widget<MondiVivi>(find.byType(MondiVivi));
    expect(lago.superati, 3);
    expect(lago.boss, isFalse);
    expect(find.bySemanticsLabel('Livello 4').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Temi e progressi distinti, nessuna animazione continua o area interattiva',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(430, 932);
    addTearDown(t.view.reset);
    CustomPainter? prima;
    for (final tema in [...figureAstrali.keys, 'Fuori atlante']) {
      for (final i in [0, 4, 10, 11]) {
        await t.pumpWidget(SizedBox.expand(
            child: MondiVivi(tema: tema, superati: i, boss: i > 10)));
        final c = t.widget<CustomPaint>(find.byType(CustomPaint)).painter!;
        if (prima != null) expect(c.shouldRepaint(prima), isTrue);
        expect(t.binding.hasScheduledFrame, isFalse);
        expect(find.byType(IgnorePointer), findsOneWidget);
        expect(t.takeException(), isNull);
        prima = c;
      }
    }
  });
}
