import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/movimento.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final ridotto in [false, true]) {
    testWidgets('Apertura orbe e ritorno, riduci movimento $ridotto', (t) async {
      final prima = GraficaVfx.qualita.value;
      addTearDown(() => GraficaVfx.qualita.value = prima);
      GraficaVfx.qualita.value = QualitaVfx.standard;
      t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: ridotto);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await t.pumpWidget(MaterialApp(theme: temaAffinity, home: const Text('A')));
      final nav = Navigator.of(t.element(find.text('A')));
      nav.push(MaterialPageRoute<void>(
        settings: const IngressoOrbe(Alignment(0, -.2), .32),
        builder: (_) => const Text('B'),
      ));
      await t.pump();
      await t.pump(const Duration(milliseconds: 70));
      final apertura = find.ancestor(of: find.text('B'), matching: find.byType(ClipPath));
      expect(apertura, ridotto ? findsNothing : findsOneWidget);
      await t.pumpAndSettle();
      expect(find.text('B'), findsOneWidget);
      nav.pop();
      await t.pumpAndSettle();
      expect(find.text('A'), findsOneWidget);
    });
  }
}
