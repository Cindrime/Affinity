import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'package:affinity/servizi/premi.dart';
import 'package:affinity/widget/avatar.dart';
import 'package:affinity/widget/collezione.dart';
import 'package:affinity/widget/scultura_3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GraficaNuova.carica);

  Future<void> chiudi(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }

  testWidgets('Bacheca mette in mostra il trofeo più recente ancora vinto',
      (t) async {
    final premi = premiTrofei;
    final g = await apriVista(t, 'it', (g) {
      g.progressi.partite = premi[1].soglia;
      g.progressi.premiStudio = {
        premi.first.id: 20,
        premi[1].id: 40,
        premi[3].id: 60, // 25 partite, la data da sola non basta.
      };
      return SchermataBacheca(gioco: g, scheda: 2);
    }, (_) async => http.Response('{}', 200));
    expect(premi[3].vinto(g.progressi), isFalse);
    final teca = find.descendant(
      of: find.byType(SchermataBacheca),
      matching: find.byType(Scultura3D),
    );
    expect(teca, findsOneWidget);
    expect(t.widget<Scultura3D>(teca).percorso, premi[1].immagine);
    expect(t.getSize(teca).shortestSide, greaterThan(80));
    await chiudi(t);
  });

  testWidgets('Il profilo mantiene il ritratto scelto dentro la cornice',
      (t) async {
    const id = 'avatar_gatta_astronauta';
    await apriVista(t, 'it', (g) {
      g.progressi.ritratto = id;
      return SchermataProfilo(gioco: g);
    }, (_) async => http.Response('{}', 200));
    final scultura = find.descendant(
      of: find.byType(AvatarCornice),
      matching: find.byType(Scultura3D),
    );
    expect(scultura, findsOneWidget);
    final ritratto = t.widget<Scultura3D>(scultura);
    expect(ritratto.percorso, Ritratto.per(id).immagine);
    expect(ritratto.stile, Stile3D.ritratto);
    await chiudi(t);
  });

  testWidgets('In vetrina un solo soggetto anche durante il cambio orbe',
      (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataNegozio(gioco: g),
        (_) async => http.Response('{}', 200));
    final iniziale = g.progressi.skin;
    final scena = find.descendant(
      of: find.byType(SchermataNegozio),
      matching: find.byType(Scultura3D),
    );
    for (final skin in SkinOrbe.tutte.skip(1).take(3)) {
      expect(scena, findsOneWidget);
      expect(t.widget<Scultura3D>(scena).percorso, skin.immagine);
      await t.tap(find.byTooltip('Avanti').first);
      await t.pump();
    }
    expect(g.progressi.skin, iniziale);
    await chiudi(t);
  });
}
