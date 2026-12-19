import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/palco_party.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Il podio non intercetta i tocchi e si ferma dopo un ingresso',
      (t) async {
    final precedente = GraficaVfx.qualita.value;
    addTearDown(() => GraficaVfx.qualita.value = precedente);
    GraficaVfx.qualita.value = QualitaVfx.standard;
    var tocchi = 0;
    Widget palco({bool ridotto = false}) => MediaQuery(
          data: MediaQueryData(disableAnimations: ridotto),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
                child: PalcoParty(
              colore: const Color(0xFFFFE598),
              podio: true,
              child: GestureDetector(
                onTap: () => tocchi++,
                behavior: HitTestBehavior.opaque,
                child: const SizedBox(width: 240, height: 96),
              ),
            )),
          ),
        );
    await t.pumpWidget(palco());
    await t.pump(const Duration(milliseconds: 220));
    expect(t.binding.hasScheduledFrame, isTrue);
    await t.tap(find.byType(PalcoParty));
    expect(tocchi, 1);
    await t.pump(const Duration(milliseconds: 1000));
    await t.pump();
    expect(t.binding.hasScheduledFrame, isFalse);
    expect(t.getSize(find.byType(PalcoParty)), const Size(240, 96));

    await t.pumpWidget(palco(ridotto: true));
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    await t.pumpWidget(palco());
    await t.pump(const Duration(milliseconds: 180));
    GraficaVfx.qualita.value = QualitaVfx.eco;
    await t.pump();
    await t.pump();
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    expect(t.binding.hasScheduledFrame, isFalse);
    await t.pumpWidget(const SizedBox());
  });
}
