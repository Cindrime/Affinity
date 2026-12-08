// «Riduci movimento» di iOS (settimo giro, dicembre 2026): l'orologio delle animazioni d'ambiente si ferma.
import 'package:affinity/servizi/ritmo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('con Riduci movimento il Ritmo non batte, senza riparte', (tester) async {
    var battiti = 0;
    void conta() => battiti++;
    Ritmo.avvia();
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    tester.binding.handleAccessibilityFeaturesChanged();
    Ritmo.aggiungi(conta);
    await tester.pump(const Duration(seconds: 1));
    expect(battiti, 0);
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    tester.binding.handleAccessibilityFeaturesChanged();
    Ritmo.tocco();
    await tester.pump(const Duration(seconds: 1));
    expect(battiti, greaterThan(10));
    Ritmo.togli(conta);
  });
}
