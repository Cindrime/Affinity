import 'package:affinity/widget/movimento.dart';
import 'package:affinity/widget/vfx_cosmici.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('La luce parte dal bordo dell’orbe e include ogni angolo alla fine', () {
    const origine = IngressoOrbe(Alignment(-.3, -.35), .31);
    for (final size in [const Size(320, 568), const Size(430, 932), const Size(1280, 800)]) {
      expect(origine.cerchio(size, 0).width, closeTo(size.shortestSide * .62, .001));
      final fine = origine.cerchio(size, 1);
      final area = Offset.zero & size;
      for (final p in [area.topLeft, area.bottomLeft, area.topRight, area.bottomRight]) {
        expect((p - fine.center).distance, lessThan(fine.width / 2));
      }
    }
  });

  testWidgets('Con navigazione accessibile il cielo non crea un ciclo di pittura', (t) async {
    final prima = GraficaVfx.qualita.value;
    addTearDown(() => GraficaVfx.qualita.value = prima);
    GraficaVfx.qualita.value = QualitaVfx.standard;
    await t.pumpWidget(const MediaQuery(
      data: MediaQueryData(accessibleNavigation: true),
      child: Stack(textDirection: TextDirection.ltr, children: [NebulosaViva(), NucleoCosmico(colore: Colors.cyan)]),
    ));
    expect(find.byType(CustomPaint), findsNothing);
  });
}
