import 'package:affinity/schermate/mappa.dart';
import 'package:affinity/servizi/ritmo.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('La mappa sospende il battito in Eco e riparte in Standard', (t) async {
    final originale = GraficaVfx.qualita.value;
    addTearDown(() => GraficaVfx.qualita.value = originale);
    GraficaVfx.qualita.value = QualitaVfx.standard;
    await apriVista(t, 'de', (g) => Builder(builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: false),
        child: SchermataMappa(gioco: g, prova: const {}))),
        (_) async => http.Response('{}', 503));
    int battiti() => t.widgetList<AnimatedBuilder>(find.descendant(
        of: find.byType(InteractiveViewer), matching: find.byType(AnimatedBuilder)))
        .where((w) => w.listenable is CicloRitmo).length;
    expect(battiti(), 1);
    GraficaVfx.qualita.value = QualitaVfx.eco;
    await t.pump();
    expect(battiti(), 0);
    GraficaVfx.qualita.value = QualitaVfx.standard;
    await t.pump();
    expect(battiti(), 1);
    await t.pumpWidget(const SizedBox());
  });
}
