import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (qualita, ridotto) in const [
    (QualitaVfx.standard, false),
    (QualitaVfx.standard, true),
    (QualitaVfx.eco, false),
  ]) {
    testWidgets('Pressione, annullamento e conferma con $qualita, movimento ridotto $ridotto', (t) async {
      final prima = GraficaVfx.qualita.value;
      addTearDown(() => GraficaVfx.qualita.value = prima);
      GraficaVfx.qualita.value = qualita;
      var tocchi = 0;
      await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: ridotto),
          child: Center(child: SizedBox(width: 220,
            child: PulsanteOro('Continua', onTap: () => tocchi++))),
        ),
      ));
      final comando = find.byType(PulsanteOro);
      final scala = find.descendant(of: comando, matching: find.byType(AnimatedScale));
      final area = t.getRect(comando);
      final dito = await t.startGesture(area.center);
      await t.pump(const Duration(milliseconds: 150));
      expect(t.getRect(comando), area);
      final fermo = ridotto || qualita == QualitaVfx.eco;
      expect(t.widget<AnimatedScale>(scala).scale, fermo ? equals(1.0) : lessThan(1.0));
      await dito.cancel();
      await t.pumpAndSettle();
      expect(tocchi, 0);
      expect(t.widget<AnimatedScale>(scala).scale, 1);
      await t.tap(comando);
      await t.pumpAndSettle();
      expect(tocchi, 1);
    });
  }
}
