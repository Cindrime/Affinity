import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/servizi/ritmo.dart';
import 'package:affinity/widget/orbi.dart';
import 'package:affinity/widget/particelle_festa.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Orbe e festa si fermano fuori dalla lista e ripartono al ritorno', (t) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await t.pumpWidget(Directionality(textDirection: TextDirection.ltr,
      child: MediaQuery(data: const MediaQueryData(size: Size(800, 600)),
        child: SingleChildScrollView(controller: scroll, child: const Column(children: [
          SizedBox(height: 200, child: Stack(children: [
            // l'orbe grande: i medaglioni piccoli (soloSfera) dal 15/12 sono fermi, vedi prova sotto
            OrbGioca(onTap: null),
            ParticelleFesta(tipo: 'neve', colore: Color(0xFFFFFFFF), accento: Color(0xFFFFFFFF)),
          ])),
          SizedBox(height: 1200),
        ])))));
    bool festa() => t.widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter).whereType<PittoreFesta>().single.a is CicloRitmo;
    int orbita() => t.widgetList<AnimatedBuilder>(find.byType(AnimatedBuilder))
        .where((w) => w.listenable is CicloRitmo).length;
    expect(festa(), isTrue);
    expect(orbita(), 2);
    scroll.jumpTo(250);
    await t.pump();
    await t.pump();
    expect(festa(), isFalse);
    expect(orbita(), 0);
    scroll.jumpTo(0);
    await t.pump();
    await t.pump();
    expect(festa(), isTrue);
    expect(orbita(), 2);
    final prima = GraficaVfx.qualita.value;
    addTearDown(() => GraficaVfx.qualita.value = prima);
    GraficaVfx.qualita.value = QualitaVfx.ultra;
    final fps = Ritmo.fps;
    GraficaVfx.qualita.value = QualitaVfx.eco;
    await t.pump();
    expect(Ritmo.fps, lessThan(fps));
    expect(festa(), isFalse);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Il ritmo comune sospende e riprende con la pagina', (t) async {
    Ritmo.avvia();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(Ritmo.inPrimoPiano, isFalse);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(Ritmo.inPrimoPiano, isTrue);
  });

  testWidgets('I medaglioni piccoli della Home sono fermi: niente anello a shader né orbita', (t) async {
    await t.pumpWidget(const Directionality(textDirection: TextDirection.ltr,
      child: MediaQuery(data: MediaQueryData(size: Size(800, 600)),
        child: Center(child: OrbGioca(onTap: null, soloSfera: true, dimensione: 68)))));
    expect(t.widgetList<AnimatedBuilder>(find.byType(AnimatedBuilder)).where((w) => w.listenable is CicloRitmo), isEmpty);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
