import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aehtra_core/aehtra_core.dart';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/catalogo_3d.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/collezione_3d.dart';
import 'package:affinity/widget/visore_3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Account> _amministratore() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return Account(prefs, Server(base: 'https://test.invalid'), Progressi(prefs))
    ..token = 'sessione-di-prova'
    ..admin = true;
}

void main() {
  tearDown(() {
    AspettoRemoto.imposta();
    GraficaVfx.simula();
  });

  test('Il catalogo abbina 160 illustrazioni a 160 GLB locali e autonomi', () {
    expect(modelli3D, hasLength(160));
    expect(modelli3D.map((m) => m.immagine).toSet(), hasLength(160));
    expect(modelli3D.map((m) => m.famiglia).toSet(), hasLength(10));
    final disponibili = Directory('assets/modelli3d')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.glb'))
        .map((f) => f.path.replaceAll('\\', '/'))
        .toSet();
    expect(disponibili, unorderedEquals(modelli3D.map((m) => m.asset)));
    for (final m in modelli3D) {
      expect(File(m.immagine).existsSync(), isTrue, reason: m.immagine);
      expect(modelloPerImmagine(m.immagine), same(m));
      expect(modelloPerImmagine(m.immagine.substring(7)), same(m));
      final dati = File(m.asset).readAsBytesSync();
      final header = ByteData.sublistView(dati);
      expect(header.getUint32(0, Endian.little), 0x46546c67, reason: m.id);
      expect(header.getUint32(4, Endian.little), 2);
      expect(header.getUint32(8, Endian.little), dati.length);
      expect(dati.length, lessThan(2 * 1024 * 1024), reason: m.id);
      final doc = jsonDecode(utf8.decode(Uint8List.sublistView(
          dati, 20, 20 + header.getUint32(12, Endian.little)))) as Map;
      expect(doc['meshes'], isNotEmpty);
      if (m.id == '0259') {
        expect((doc['nodes'] as List).where((n) => n['name'] == 'Fiocco'),
            hasLength(1));
        expect((doc['meshes'] as List).length, greaterThan(1));
      }
      expect(doc['images'], isNotEmpty);
      for (final entry in [...doc['buffers'], ...doc['images']]) {
        expect((entry as Map).containsKey('uri'), isFalse, reason: m.id);
      }
    }
  });

  test('Nomi e materiali del visore esistono in ogni lingua', () {
    for (final l in ['en', 'es', 'pt', 'fr', 'de']) {
      final testi =
          jsonDecode(File('assets/lingue/$l.json').readAsStringSync()) as Map;
      final chiavi = {
        'Galleria 3D',
        'Argilla',
        'Illustrazione',
        'Guarda in 3D',
        '{n} giorni',
        for (final m in modelli3D) m.famiglia,
        for (final m in modelli3D)
          if (m.famiglia != 'Serie') m.nome
      };
      for (final k in chiavi) {
        expect(testi[k], isNotEmpty, reason: '$l · $k');
      }
    }
  });

  testWidgets(
      'Interruttore spento e percorsi non previsti nascondono gli accessi',
      (tester) async {
    final path = modelli3D.first.immagine;
    expect(haModello3D(path), isTrue);
    expect(haModello3D('https://example.invalid/$path'), isFalse);
    AspettoRemoto.imposta(regole: {'funzioni.collezione_3d': false});
    expect(haModello3D(path), isFalse);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AccessoCollezione3D(account: await _amministratore()))));
    expect(find.text('Galleria 3D'), findsNothing);
    expect(find.byTooltip('Guarda in 3D'), findsNothing);
  });

  testWidgets('Anche con il 3D attivo il giocatore non ha accesso al visore',
      (tester) async {
    final account = await _amministratore()
      ..admin = false;
    expect(haModello3D(modelli3D.first.immagine), isTrue);
    for (final compatto in [true, false]) {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body:
                  AccessoCollezione3D(account: account, compatto: compatto))));
      expect(find.byIcon(Icons.view_in_ar_outlined), findsNothing);
      expect(find.text('Galleria 3D'), findsNothing);
      expect(find.byType(Visore3D), findsNothing);
    }
  });

  testWidgets('Il dettaglio interno perde accesso alla scadenza della sessione',
      (tester) async {
    final account = await _amministratore();
    GraficaVfx.simula(calore: 2);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: AccessoCollezione3D(account: account))));
    await tester.tap(find.text('Galleria 3D'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('scultura-0102')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Modello successivo'), findsOneWidget);
    account.token = null;
    await tester.tap(find.byTooltip('Modello successivo'));
    await tester.pumpAndSettle();
    expect(find.text('Catalogo non disponibile.'), findsOneWidget);
    expect(find.byTooltip('Modello successivo'), findsNothing);
    expect(find.byType(Visore3D), findsNothing);
  });

  testWidgets(
      'Un vecchio pulsante non apre il catalogo dopo il cambio di ruolo',
      (tester) async {
    final account = await _amministratore();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: AccessoCollezione3D(account: account))));
    account.admin = false;
    await tester.tap(find.text('Galleria 3D'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byType(AccessoCollezione3D), findsOneWidget);
    account.admin = true;
    account.token = null;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: AccessoCollezione3D(account: account))));
    expect(find.text('Galleria 3D'), findsNothing);
  });

  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(760, 360)
  ]) {
    testWidgets('Galleria, filtro e protezione termica $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      GraficaVfx.simula(calore: 2);
      await tester.pumpWidget(MaterialApp(
          theme: temaAffinity,
          home: Scaffold(
              body: Center(
                  child:
                      AccessoCollezione3D(account: await _amministratore())))));
      await tester.tap(find.text('Galleria 3D'));
      await tester.pumpAndSettle();
      expect(find.byType(Visore3D), findsNothing);
      await tester.tap(find.text('Coppe'));
      await tester.pumpAndSettle();
      expect(find.text('17'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('scultura-0102')));
      await tester.pumpAndSettle();
      expect(
          find.text('Vista 2D per proteggere il dispositivo'), findsOneWidget);
      expect(find.byType(Visore3D), findsNothing);
      await tester.tap(find.byTooltip('Indietro'));
      await tester.pumpAndSettle();
      expect(find.text('17'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Eco manuale tiene il dettaglio in 2D anche senza avviso termico',
      (tester) async {
    addTearDown(() => GraficaVfx.imposta(QualitaVfx.standard));
    await GraficaVfx.imposta(QualitaVfx.eco);
    expect(GraficaVfx.protezione.value, isNull);
    await tester.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: Scaffold(
            body: Center(
                child:
                    AccessoCollezione3D(account: await _amministratore())))));
    await tester.tap(find.text('Galleria 3D'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('scultura-0102')));
    await tester.pumpAndSettle();
    expect(find.text('Vista 2D per proteggere il dispositivo'), findsOneWidget);
    expect(find.byType(Visore3D), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Sfogliare dieci modelli avvia solo il visore finale',
      (tester) async {
    GraficaVfx.simula(calore: 2);
    await tester.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: Scaffold(
            body: Center(
                child:
                    AccessoCollezione3D(account: await _amministratore())))));
    await tester.tap(find.text('Galleria 3D'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coppe'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('scultura-0102')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.byTooltip('Modello successivo'));
      if (i == 0) GraficaVfx.simula();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Visore3D), findsNothing);
    }
    await tester.pump(const Duration(milliseconds: 85));
    final coppe = modelli3D.where((m) => m.famiglia == 'Coppe').toList();
    final indice = coppe.indexWhere((m) => m.id == '0102');
    final finale = coppe[(indice + 10) % coppe.length];
    expect(tester.widget<Visore3D>(find.byType(Visore3D)).asset, finale.asset);
    await tester.pumpWidget(const SizedBox());
  });
}
