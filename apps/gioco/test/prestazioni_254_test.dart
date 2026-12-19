import 'package:affinity/schermate/mappa.dart';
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
        child: SchermataMappa(gioco: g, prova: {
          'parole': {g.catalogo.tutti.first.parolaItaliana: {'c': 4}},
        }))),
        (_) async => http.Response('{}', 503));
    // Il battito ora ridisegna solo il livello degli aloni. Il test non
    // dipende dalla frequenza del timer di sistema.
    AloniMappa aloni() => t.widgetList<CustomPaint>(find.descendant(
        of: find.byType(InteractiveViewer), matching: find.byType(CustomPaint)))
        .map((w) => w.painter).whereType<AloniMappa>().single;
    expect(aloni().punti, hasLength(1));
    final battito = aloni().battito;
    expect(battito, isNotNull);
    GraficaVfx.qualita.value = QualitaVfx.eco;
    await t.pump();
    expect(aloni().battito, isNull);
    GraficaVfx.qualita.value = QualitaVfx.standard;
    await t.pump();
    expect(aloni().battito, same(battito));
    await t.pumpWidget(const SizedBox());
  });
}
