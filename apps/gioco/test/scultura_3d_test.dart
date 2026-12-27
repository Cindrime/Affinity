import 'dart:io';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/catalogo_3d.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/scultura_3d.dart';
import 'package:affinity/widget/visore_3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    GraficaVfx.qualita.value = QualitaVfx.standard;
    AspettoRemoto.imposta();
  });
  tearDown(() {
    GraficaVfx.simula();
    AspettoRemoto.imposta();
  });
  test('Ogni GLB ha una miniatura WebP locale e leggera', () {
    for (final m in modelli3D) {
      final f = File('assets/modelli3d/miniature/${m.id}.webp');
      expect(f.lengthSync(), lessThan(120000), reason: m.id);
      expect(String.fromCharCodes(f.readAsBytesSync().sublist(8, 12)), 'WEBP');
    }
  });

  Widget prova({bool ridotto = false}) => Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
          data: MediaQueryData(disableAnimations: ridotto),
          child: const Row(children: [
            SizedBox.square(
                dimension: 120,
                child: Scultura3D(
                    percorso: 'orbe:base',
                    stile: Stile3D.orbe,
                    alternativa: Text('A'))),
            SizedBox.square(
                dimension: 140,
                child: Scultura3D(
                    percorso: 'orbe:base',
                    stile: Stile3D.orbe,
                    priorita: 10,
                    alternativa: Text('B'))),
          ])));
  testWidgets('Un solo soggetto, protezione termica e ripresa controllata',
      (t) async {
    GraficaVfx.simula(calore: 2);
    await t.pumpWidget(prova());
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(Visore3D), findsNothing);
    GraficaVfx.simula();
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(Visore3D), findsOneWidget);
    expect(t.getSize(find.byType(Visore3D)).width, 140);
    GraficaVfx.simula(risparmio: true);
    await t.pump();
    expect(find.byType(Visore3D), findsNothing);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Rispetta movimento ridotto, interruttore e sfondo', (t) async {
    await t.pumpWidget(prova(ridotto: true));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(Visore3D), findsNothing);
    AspettoRemoto.imposta(regole: {'funzioni.sculture_3d': false});
    await t.pumpWidget(prova());
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(Visore3D), findsNothing);
    AspettoRemoto.imposta();
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(Visore3D), findsNothing);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(Visore3D), findsOneWidget);
    t.binding.handleMemoryPressure();
    await t.pump();
    expect(find.byType(Visore3D), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Sotto 28 punti resta la miniatura senza avviare WebGL',
      (t) async {
    await t.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
            child: SizedBox.square(
                dimension: 27,
                child: Scultura3D(
                    percorso: modelli3D.first.immagine,
                    alternativa: const Text('A'))))));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(Visore3D), findsNothing);
    expect(find.byType(Miniatura3D), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
