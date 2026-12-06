import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/servizi/ritmo.dart';
import 'package:flutter_test/flutter_test.dart';

/// Correzioni contro il surriscaldamento: Eco automatico, pausa senza tocchi, nebulosa più lenta.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('col Risparmio energetico o col telefono caldo la grafica diventa Eco, poi torna alla scelta', () async {
    await GraficaVfx.imposta(QualitaVfx.ultra);
    expect(GraficaVfx.qualita.value, QualitaVfx.ultra);
    GraficaVfx.simula(calore: 1);
    expect(GraficaVfx.qualita.value, QualitaVfx.standard);
    expect(GraficaVfx.scelta.value, QualitaVfx.ultra);
    GraficaVfx.simula(calore: 2);
    expect(GraficaVfx.qualita.value, QualitaVfx.eco);
    expect(GraficaVfx.protezione.value, isNotNull);
    GraficaVfx.simula(risparmio: true);
    expect(GraficaVfx.qualita.value, QualitaVfx.eco);
    GraficaVfx.simula();
    expect(GraficaVfx.qualita.value, QualitaVfx.ultra);
    expect(GraficaVfx.protezione.value, isNull);
    await GraficaVfx.imposta(QualitaVfx.standard);
    GraficaVfx.simula(calore: 1);
    expect(GraficaVfx.qualita.value, QualitaVfx.standard, reason: 'tiepido non tocca Standard');
    GraficaVfx.simula();
  });

  testWidgets('le animazioni si fermano dopo 15 secondi senza tocchi e ripartono al tocco', (tester) async {
    await tester.runAsync(() async {
      Ritmo.tocco();
      final ciclo = CicloRitmo(1)..repeat();
      var battiti = 0;
      void conta() => battiti++;
      ciclo.addListener(conta);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(battiti, greaterThan(3));
      await Future<void>.delayed(Ritmo.riposo + const Duration(milliseconds: 500));
      final aRiposo = battiti;
      final valoreFermo = ciclo.value;
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(battiti, aRiposo, reason: 'a riposo non si ridisegna niente');
      expect(ciclo.value, valoreFermo, reason: 'e l\'animazione resta dove era');
      Ritmo.tocco();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(battiti, greaterThan(aRiposo + 3), reason: 'al tocco riparte');
      ciclo.removeListener(conta);
      ciclo.dispose();
    });
  });

  testWidgets('un ciclo con fpsMassimi batte meno spesso', (tester) async {
    await tester.runAsync(() async {
      Ritmo.tocco();
      final veloce = CicloRitmo(40)..repeat();
      final lento = CicloRitmo(40, fpsMassimi: 10)..repeat();
      var v = 0, l = 0;
      void cv() => v++;
      void cl() => l++;
      veloce.addListener(cv);
      lento.addListener(cl);
      await Future<void>.delayed(const Duration(milliseconds: 1000));
      expect(v, greaterThan(20));
      expect(l, inInclusiveRange(7, 12));
      veloce.removeListener(cv);
      lento.removeListener(cl);
    });
  });
}
