// VoiceOver nei minigiochi (nono giro, dicembre 2026): Intruso annuncia l'esito, in Ordina
// le parole si spostano con le azioni di VoiceOver (non serve trascinare).
import 'dart:io';

import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Percorsi extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  final String d;
  _Percorsi(this.d);
  @override
  Future<String?> getApplicationSupportPath() async => d;
  @override
  Future<String?> getApplicationDocumentsPath() async => d;
  @override
  Future<String?> getTemporaryPath() async => d;
}

Future<(Gioco, List<String>)> _prepara(WidgetTester tester) async {
  final annunci = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (m) async {
    final mappa = m as Map;
    if (mappa['type'] == 'announce') annunci.add((mappa['data'] as Map)['message'] as String);
    return null;
  });
  final dati = Directory.systemTemp.createTempSync('vo-mini');
  addTearDown(() => dati.deleteSync(recursive: true));
  PathProviderPlatform.instance = _Percorsi(dati.path);
  SharedPreferences.setMockInitialValues({});
  return ((await tester.runAsync(Gioco.carica))!, annunci);
}

void main() {
  testWidgets('Intruso: VoiceOver dice se hai indovinato e qual era l\'intruso', (tester) async {
    final semantica = tester.ensureSemantics();
    final (g, annunci) = await _prepara(tester);
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataIntruso(gioco: g)));
    await tester.pump(const Duration(milliseconds: 300));
    final scelta = find.descendant(of: find.byType(InkWell), matching: find.byType(Text)).last;
    await tester.tap(scelta);
    await tester.pump(const Duration(milliseconds: 100));
    expect(annunci.where((a) => a.contains('intruso')), isNotEmpty);
    expect(annunci.last, contains('Le altre erano di'));
    await tester.pump(const Duration(seconds: 2));
    semantica.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Ordina: le parole hanno le azioni per spostarle', (tester) async {
    final semantica = tester.ensureSemantics();
    final (g, _) = await _prepara(tester);
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataOrdina(gioco: g)));
    await tester.pump(const Duration(milliseconds: 300));
    final lista = find.byType(ReorderableListView);
    expect(lista, findsOneWidget);
    final primo = tester.getSemantics(find.descendant(of: lista, matching: find.textContaining('1.')).first);
    final azioni = <String?>[];
    void raccogli(SemanticsNode? n) {
      for (var x = n; x != null; x = x.parent) {
        for (final id in x.getSemanticsData().customSemanticsActionIds ?? const <int>[]) {
          azioni.add(CustomSemanticsAction.getAction(id)?.label);
        }
      }
    }
    raccogli(primo);
    expect(azioni, isNotEmpty, reason: 'VoiceOver deve poter spostare la parola');
    semantica.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Svela: VoiceOver non svela l\'immagine ma dice quanto è scoperta', (tester) async {
    final semantica = tester.ensureSemantics();
    final (g, _) = await _prepara(tester);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataSvela(gioco: g)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel(RegExp(r'^Immagine nascosta: \d+ riquadri scoperti su \d+$')), findsOneWidget);
    semantica.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
