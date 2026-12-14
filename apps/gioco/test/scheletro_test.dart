import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/scheletro.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget lista({bool fermo = false, bool accessibile = false}) => Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: fermo, accessibleNavigation: accessibile),
      child: const Align(child: SizedBox(width: 220, height: 160, child: Scheletro())),
    ),
  );

  testWidgets('Una sola animazione si arresta quando cambia la preferenza', (tester) async {
    await tester.pumpWidget(lista());
    expect(find.byType(FadeTransition), findsOneWidget);
    expect(find.bySemanticsLabel('Caricamento…'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<FadeTransition>(find.byType(FadeTransition)).opacity.value, greaterThan(.55));
    await tester.pumpWidget(lista(fermo: true));
    await tester.pumpAndSettle();
    expect(find.byType(FadeTransition), findsNothing);
    expect(find.byType(ListView), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Navigazione accessibile e modalità Eco restano statiche', (tester) async {
    final prima = GraficaVfx.qualita.value;
    addTearDown(() => GraficaVfx.qualita.value = prima);
    await tester.pumpWidget(lista(accessibile: true));
    expect(find.byType(FadeTransition), findsNothing);
    await tester.pumpWidget(lista());
    GraficaVfx.qualita.value = QualitaVfx.eco;
    await tester.pumpAndSettle();
    expect(find.byType(FadeTransition), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
