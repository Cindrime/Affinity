import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/servizi/ritmo.dart';
import 'package:flutter_test/flutter_test.dart';

/// Correzioni contro il surriscaldamento: Eco automatico, pausa senza tocchi, nebulosa più lenta.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('col Risparmio energetico o col telefono caldo la grafica diventa Eco, poi torna alla scelta', () async {
    GraficaVfx.tiepidoEco.value = false; // interruttore «Protezione dal calore» spento: comportamento di prima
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
    GraficaVfx.tiepidoEco.value = true;
  });

  test('«Protezione dal calore» accesa (predefinita): già da tiepido la grafica diventa Eco, poi torna', () async {
    expect(GraficaVfx.tiepidoEco.value, isTrue, reason: 'acceso di default');
    await GraficaVfx.imposta(QualitaVfx.standard);
    GraficaVfx.simula(calore: 1);
    expect(GraficaVfx.qualita.value, QualitaVfx.eco);
    expect(GraficaVfx.protezione.value, isNotNull);
    expect(GraficaVfx.scelta.value, QualitaVfx.standard, reason: 'la scelta del giocatore non cambia');
    // l'admin spegne l'interruttore mentre il telefono è tiepido: si torna subito alla grafica scelta
    GraficaVfx.tiepidoEco.value = false;
    expect(GraficaVfx.qualita.value, QualitaVfx.standard);
    GraficaVfx.tiepidoEco.value = true;
    expect(GraficaVfx.qualita.value, QualitaVfx.eco);
    GraficaVfx.simula();
    expect(GraficaVfx.qualita.value, QualitaVfx.standard);
    expect(GraficaVfx.protezione.value, isNull);
  });

  testWidgets('le animazioni si fermano dopo il riposo senza tocchi e ripartono al tocco', (tester) async {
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
      expect(v, greaterThan(14));
      expect(l, inInclusiveRange(7, 12));
      veloce.removeListener(cv);
      lento.removeListener(cl);
    });
  });

  testWidgets('con la grafica Eco l\'orologio delle animazioni è fermo del tutto (anche cornici e stemmi)', (tester) async {
    await tester.runAsync(() async {
      Ritmo.tocco();
      final prima = GraficaVfx.qualita.value;
      final ciclo = CicloRitmo(1)..repeat();
      var battiti = 0;
      void conta() => battiti++;
      ciclo.addListener(conta);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(battiti, greaterThan(2));
      expect(Ritmo.sveglio.value, isTrue);
      GraficaVfx.qualita.value = QualitaVfx.eco;
      expect(Ritmo.sveglio.value, isFalse);
      final fermo = battiti;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(battiti, fermo);
      GraficaVfx.qualita.value = prima;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(battiti, greaterThan(fermo + 2));
      ciclo.removeListener(conta);
      ciclo.dispose();
    });
  });

  test('battiti e riposo arrivano dal server', () {
    Ritmo.configura(fps: 12, riposoSecondi: 7);
    expect(Ritmo.fps, GraficaVfx.qualita.value == QualitaVfx.standard ? 12 : 18);
    expect(Ritmo.riposo, const Duration(seconds: 7));
    Ritmo.configura(fps: 500, riposoSecondi: 0);
    expect(Ritmo.riposo, const Duration(seconds: 3));
    Ritmo.configura(fps: 20, riposoSecondi: 10);
  });
}
