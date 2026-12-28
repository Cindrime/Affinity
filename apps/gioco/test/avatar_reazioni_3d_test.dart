import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/catalogo_3d.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/avatar.dart';
import 'package:affinity/widget/scultura_3d.dart';
import 'package:affinity/widget/visore_3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    AspettoRemoto.imposta();
    GraficaVfx.simula();
    GraficaVfx.qualita.value = QualitaVfx.standard;
  });
  tearDown(() {
    AspettoRemoto.imposta();
    GraficaVfx.simula();
  });
  final scena = find.byType(Scultura3D);
  final volto = find.byType(AvatarDiProfilo);
  final tocco = find.descendant(of: volto, matching: find.byType(InkWell));
  Widget pagina(Widget child) =>
      MaterialApp(home: Scaffold(body: Center(child: child)));
  const profilo = AvatarDiProfilo(
    ritratto: 'avatar_volpe',
    cornice: 'nessuna',
    dimensione: 118,
  );

  testWidgets(
      'Il busto reagisce solo dopo il caricamento e si ferma in riserva',
      (t) async {
    await t.pumpWidget(pagina(profilo));
    expect(t.widget<InkWell>(tocco).onTap, isNull);
    await t.pump(const Duration(milliseconds: 220));
    t.widget<Visore3D>(find.byType(Visore3D)).onPronto(true);
    await t.pump();
    expect(t.widget<InkWell>(tocco).onTap, isNotNull);
    final stato = t.state(scena);
    var n = 0;
    for (final gesto in [...Reazione3D.values, Reazione3D.saluto]) {
      await t.tap(volto);
      await t.pump();
      expect(t.state(scena), same(stato));
      expect(t.widget<Scultura3D>(scena).reazione, gesto);
      expect(t.widget<Scultura3D>(scena).impulso, ++n);
    }
    AspettoRemoto.imposta(regole: {'funzioni.gesti_ritratto': false});
    await t.pump();
    expect(t.widget<InkWell>(tocco).onTap, isNull);
    expect(t.widget<Scultura3D>(scena).impulso, n);
    expect(find.byType(Visore3D), findsNothing);
    AspettoRemoto.imposta();
    await t.pump();
    expect(t.widget<InkWell>(tocco).onTap, isNull);
    await t.pump(const Duration(milliseconds: 220));
    t.widget<Visore3D>(find.byType(Visore3D)).onPronto(true);
    await t.pump();
    expect(t.widget<InkWell>(tocco).onTap, isNotNull);
    GraficaVfx.simula(batteriaBassa: true);
    await t.pump();
    expect(t.widget<InkWell>(tocco).onTap, isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Con memoria insufficiente il ritratto perde il comando',
      (t) async {
    await t.pumpWidget(pagina(profilo));
    await t.pump(const Duration(milliseconds: 220));
    t.widget<Visore3D>(find.byType(Visore3D)).onPronto(true);
    await t.pump();
    expect(t.widget<InkWell>(tocco).onTap, isNotNull);
    t.binding.handleMemoryPressure();
    await t.pump();
    await t.pump();
    expect(find.byType(Visore3D), findsNothing);
    expect(t.widget<InkWell>(tocco).onTap, isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Nessuna interazione promessa con il movimento ridotto o senza GLB',
      (t) async {
    await t.pumpWidget(pagina(const MediaQuery(
        data: MediaQueryData(disableAnimations: true), child: profilo)));
    expect(t.widget<InkWell>(tocco).onTap, isNull);
    await t.pumpWidget(pagina(const AvatarDiProfilo(
        ritratto: 'avatar', cornice: 'nessuna', dimensione: 118)));
    expect(scena, findsNothing);
    expect(t.widget<InkWell>(tocco).onTap, isNull);
  });

  testWidgets(
      'I gesti raggiungono tutti i 22 busti in primo piano e non attivano le miniature',
      (t) async {
    final ritratti =
        Ritratto.tutti.where((r) => modelloPerImmagine(r.immagine) != null);
    expect(
        ritratti.map((r) => r.immagine).toSet(),
        modelli3D
            .where((m) => m.famiglia == 'Avatar')
            .map((m) => m.immagine)
            .toSet());
    expect(ritratti, hasLength(22));
    for (final r in ritratti) {
      await t.pumpWidget(pagina(AvatarCornice(
          cornice: 'nessuna',
          ritratto: r.id,
          primoPiano: true,
          reazione: Reazione3D.vittoria,
          impulso: 3)));
      final glb = t.widget<Scultura3D>(scena);
      expect(glb.percorso, r.immagine);
      expect(glb.reazione, Reazione3D.vittoria);
      expect(glb.impulso, 3);
    }
    await t.pumpWidget(pagina(const AvatarCornice(
        cornice: 'nessuna', ritratto: 'avatar_volpe', impulso: 4)));
    expect(scena, findsNothing);
    expect(find.byType(Miniatura3D), findsOneWidget);
  });
}
