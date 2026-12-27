import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/collezione.dart';
import 'package:affinity/widget/home/sala_celeste.dart';
import 'package:affinity/widget/orbi.dart';
import 'package:affinity/widget/scultura_3d.dart';
import 'package:affinity/widget/vetro_orbe.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    final orbe = Aspetto.orbe;
    final qualita = GraficaVfx.qualita.value;
    addTearDown(() {
      Aspetto.orbe = orbe;
      GraficaVfx.qualita.value = qualita;
    });
    GraficaVfx.qualita.value = QualitaVfx.eco;
  });

  testWidgets('Ogni trama usa esclusivamente la propria scultura', (t) async {
    for (final skin in SkinOrbe.tutte) {
      await t.pumpWidget(MaterialApp(
        home: Center(
          child: SizedBox.square(
            dimension: 180,
            child: VetroOrbe(trama: skin.trama),
          ),
        ),
      ));
      final superficie = t.widget<Scultura3D>(find.byType(Scultura3D));
      expect(
          superficie.percorso, skin.prezzo == 0 ? 'orbe:base' : skin.immagine);
      expect(superficie.stile, Stile3D.orbe);
    }
    await t.pumpWidget(const MaterialApp(
      home: VetroOrbe(trama: 'assets/grafica/skin/futura_trama.webp'),
    ));
    expect(find.byType(Scultura3D), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Il vetro si allinea alla sfera dipinta nelle due sale e lascia giocare',
      (t) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var avvii = 0;
    for (final misura in const [
      Size(320, 568),
      Size(430, 932),
      Size(844, 390)
    ]) {
      t.view.physicalSize = misura;
      final larga = misura.width > misura.height;
      final sfera = larga
          ? FondaleSalaLarga.sfera(misura)
          : FondaleSalaCeleste.sfera(misura);
      await t.pumpWidget(MaterialApp(
        home: Stack(fit: StackFit.expand, children: [
          if (larga) const FondaleSalaLarga() else const FondaleSalaCeleste(),
          Positioned.fromRect(
            rect: sfera,
            child: NucleoCeleste(
              orbita: sfera.width,
              onTap: () => avvii++,
              etichetta: 'Gioca',
            ),
          ),
        ]),
      ));
      expect(t.getCenter(find.byType(Scultura3D)).dx,
          closeTo(sfera.center.dx, .01));
      expect(t.getCenter(find.byType(Scultura3D)).dy,
          closeTo(sfera.center.dy, .01));
      await t.tapAt(sfera.center);
      await t.pump();
      expect(t.takeException(), isNull);
    }
    expect(avvii, 3);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Le comete ripartono uscendo da Eco e si fermano se torna il calore',
      (t) async {
    await t.pumpWidget(MaterialApp(
      home: Center(
          child: NucleoCeleste(orbita: 180, onTap: () {}, etichetta: 'Gioca')),
    ));
    final orbite = find.descendant(
      of: find.byType(NucleoCeleste),
      matching: find.byType(CustomPaint),
    );
    expect(orbite, findsNothing);
    GraficaVfx.qualita.value = QualitaVfx.standard;
    await t.pump();
    expect(orbite, findsOneWidget);
    GraficaVfx.qualita.value = QualitaVfx.eco;
    await t.pump();
    expect(orbite, findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('A parità di record ogni nuovo tentativo dà un solo impulso',
      (t) async {
    Aspetto.orbe = SkinOrbe.per('orbe_fenice').trama;
    for (final ordine in [null, 1, 2, 2, 3]) {
      await t.pumpWidget(MaterialApp(
        home: Center(
          child: OrbAffinita(
            percentuale: ordine == null ? 0 : 75,
            parola: ordine == null ? null : 'test',
            ultimoTentativo: ordine,
            dimensione: 82,
            nucleoAnimato: false,
          ),
        ),
      ));
      final superficie = t.widget<Scultura3D>(find.byType(Scultura3D));
      expect(superficie.impulso, ordine ?? -1);
      expect(superficie.percorso, 'assets/grafica/skin/orbe_fenice.webp');
      expect(
          t.getSize(find.byType(OrbAffinita)), const Size(82 * 1.5, 82 * 1.05));
    }
    await t.pumpWidget(const SizedBox());
  });
}
