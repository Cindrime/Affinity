import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:affinity/schermate/lega.dart';
import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/catalogo_3d.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/icona_ricompensa.dart';
import 'package:affinity/widget/scrigno_premio_3d.dart';
import 'package:affinity/widget/scultura_3d.dart';
import 'package:affinity/widget/visore_3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GraficaNuova.carica);
  tearDown(() {
    AspettoRemoto.imposta();
    GraficaVfx.simula();
  });

  test('Il modello del forziere ha il coperchio incernierato sul retro', () {
    final modello = modelloPerImmagine(percorsoRicompensa(Bottino.scrigno))!;
    final dati = File(modello.asset).readAsBytesSync();
    final fine = 20 + ByteData.sublistView(dati).getUint32(12, Endian.little);
    final glb =
        jsonDecode(utf8.decode(Uint8List.sublistView(dati, 20, fine))) as Map;
    final nodi = (glb['nodes'] as List).cast<Map>();
    final coperchio = nodi.singleWhere((n) => n['name'] == 'Coperchio');
    final base = nodi.singleWhere((n) => n['name'] == 'Cofano');
    expect(coperchio['mesh'], isNot(equals(base['mesh'])));
    expect((coperchio['translation'] as List)[2], lessThan(-.2));
    expect(
        (coperchio['children'] as List), isNot(contains(nodi.indexOf(base))));
  });

  testWidgets(
      'Forziere, premio e ritorno al disegno durante la protezione termica',
      (t) async {
    await t.pumpWidget(const MaterialApp(
      color: Color(0xFF141832),
      home: Center(child: ScrignoPremio3D(premio: Bottino.scudo)),
    ));
    final scultura = t.widget<Scultura3D>(find.byType(Scultura3D));
    expect(scultura.percorso, percorsoRicompensa(Bottino.scrigno));
    expect(scultura.stile, Stile3D.scrigno);
    expect(scultura.impulso, 1);
    final scudo = find.byWidgetPredicate((w) =>
        w is Miniatura3D && w.percorso == percorsoRicompensa(Bottino.scudo));
    expect(scudo, findsNothing);
    scultura.onPronto!(true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 525));
    expect(scudo, findsOneWidget);
    GraficaVfx.simula(calore: 2);
    await t.pump();
    expect(scudo, findsNothing);
    expect(find.byType(Scultura3D), findsNothing);
    expect(find.byType(Visore3D), findsNothing);
    expect(
        find.image(
            const AssetImage('assets/grafica/ricompense/scrigno_aperto.png')),
        findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Ruota e incisioni restano concentriche e il saldo non cambia',
      (t) async {
    final gioco = await apriVista(t, 'it', (g) {
      g.progressi.monete = 105;
      return SchermataRuota(gioco: g);
    }, (_) async => http.Response('{}', 503));
    final disco = find
        .byWidgetPredicate((w) => w is Scultura3D && w.stile == Stile3D.ruota);
    expect(t.widget<Scultura3D>(disco).percorso,
        'assets/grafica/arte/ruota_astrale.webp');
    expect(t.getSize(disco).aspectRatio, 1);
    final incisioni = find
        .ancestor(
            of: disco,
            matching: find.byWidgetPredicate(
                (w) => w is CustomPaint && w.foregroundPainter != null))
        .first;
    expect(t.getCenter(disco), t.getCenter(incisioni));
    expect(t.getSize(disco), t.getSize(incisioni));
    expect(gioco.progressi.monete, 105);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('La coppa della Lega usa il metallo della divisione reale',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => SchermataLega(gioco: g, prova: const {
              'divisione': 'Argento',
              'membri': [],
            }),
        (_) async => http.Response('{}', 503),
        registrato: true);
    expect(
        find.byWidgetPredicate((w) =>
            w is Scultura3D &&
            w.percorso == 'assets/grafica/coppe/coppa_lega_argento.webp'),
        findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
