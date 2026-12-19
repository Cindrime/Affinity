import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/partita/aurora.dart';
import 'package:affinity/widget/regia_esito.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('La scia termina, riparte al nuovo invio e si ferma in Eco',
      (t) async {
    final prima = GraficaVfx.qualita.value;
    addTearDown(() => GraficaVfx.qualita.value = prima);
    GraficaVfx.qualita.value = QualitaVfx.standard;
    Future<void> mostra(int? impulso, {bool riduci = false}) async {
      await t.pumpWidget(MediaQuery(
        data: MediaQueryData(disableAnimations: riduci),
        child: Center(
            child: SizedBox(
          width: 312,
          height: 94,
          child: AuroraTentativo(
            record: 90,
            ultimo: 40,
            diametro: 82,
            impulso: impulso,
            risolta: false,
          ),
        )),
      ));
      await t.pump(const Duration(milliseconds: 220));
    }

    final superficie = find.byType(CustomPaint);
    await mostra(null);
    expect(superficie, paintsExactlyCountTimes(#drawLine, 0));
    await mostra(2);
    expect(superficie, paints..line());
    await t.pump(const Duration(milliseconds: 410));
    expect(superficie, paintsExactlyCountTimes(#drawLine, 0));
    await mostra(2);
    expect(superficie, paintsExactlyCountTimes(#drawLine, 0));
    await mostra(3);
    expect(superficie, paints..line());
    GraficaVfx.qualita.value = QualitaVfx.eco;
    await t.pump();
    expect(superficie, paintsExactlyCountTimes(#drawLine, 0));
    GraficaVfx.qualita.value = QualitaVfx.standard;
    await mostra(4, riduci: true);
    expect(superficie, paintsExactlyCountTimes(#drawLine, 0));
    expect(t.binding.transientCallbackCount, 0);
  });

  testWidgets('La luce della soluzione segue il salto della premiazione',
      (t) async {
    final prima = GraficaVfx.qualita.value;
    addTearDown(() => GraficaVfx.qualita.value = prima);
    GraficaVfx.qualita.value = QualitaVfx.standard;
    await t.pumpWidget(const MediaQuery(
      data: MediaQueryData(),
      child: RegiaEsito(child: AuroraEsito()),
    ));
    await t.pump(const Duration(milliseconds: 320));
    expect(find.byType(CustomPaint), paints..line());
    await t.tapAt(const Offset(100, 100));
    await t.pump();
    expect(find.byType(CustomPaint), paintsExactlyCountTimes(#drawLine, 0));
    expect(t.binding.transientCallbackCount, 0);
  });
}
