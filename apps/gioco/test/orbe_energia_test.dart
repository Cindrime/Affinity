import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/orbi.dart';
import 'package:affinity/widget/ritmo_visibile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Due raggi sull’orbe dal 90%, fermi con Eco o movimento ridotto', (t) async {
    final scelta = GraficaVfx.qualita.value;
    addTearDown(() => GraficaVfx.qualita.value = scelta);
    final corona = find.descendant(
      of: find.byType(RitmoVisibile),
      matching: find.byType(CustomPaint),
    );
    Future<void> mostra(double record, {bool riduci = false}) async {
      await t.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: riduci),
          child: Center(
            child: OrbAffinita(
              percentuale: record,
              parola: 'test',
              dimensione: 82,
              nucleoAnimato: false,
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 350));
    }

    GraficaVfx.qualita.value = QualitaVfx.standard;
    await mostra(89.99);
    expect(corona, paintsExactlyCountTimes(#drawPath, 0));
    await mostra(90);
    expect(corona, paintsExactlyCountTimes(#drawPath, 2));
    expect(corona, paints..line());
    await mostra(99, riduci: true);
    expect(corona, paintsExactlyCountTimes(#drawPath, 2));
    expect(corona, paintsExactlyCountTimes(#drawLine, 0));
    GraficaVfx.qualita.value = QualitaVfx.eco;
    await mostra(100);
    expect(corona, paintsExactlyCountTimes(#drawPath, 2));
    expect(corona, paintsExactlyCountTimes(#drawLine, 0));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
