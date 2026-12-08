// VoiceOver nella partita (sesto giro, dicembre 2026): orbe letto con parola/percentuale/temperatura,
// esito di ogni parola annunciato, campo parola e gemme degli indizi leggibili, accenti raggiungibili
// come azioni del tasto. Più l'indicatore dell'ultima parola sotto l'orbe (freccia + numero piccolo).
import 'dart:io';

import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/porta_motore.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';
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

Future<void> _scrivi(WidgetTester tester, String parola) async {
  final tastiera = find.byType(Tastiera);
  for (final c in senzaAccenti(parola).split('')) {
    await tester.tap(find.descendant(of: tastiera, matching: find.text(c)).first, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 30));
  }
  await tester.tap(find.descendant(of: tastiera, matching: find.text(tr('Invia'))).first, warnIfMissed: false);
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  test('direzione e frase dell\'ultima parola', () {
    expect(direzioneTentativo(40, null), DirezioneTentativo.primo);
    expect(direzioneTentativo(40, 30), DirezioneTentativo.su);
    expect(direzioneTentativo(20, 30), DirezioneTentativo.giu);
    expect(direzioneTentativo(30, 30), DirezioneTentativo.uguale);
    final f = fraseTentativo(const Tentativo('mare', 62.5, 2), 40, record: true);
    expect(f, contains('mare'));
    expect(f, contains(formattaPct(62.5)));
    expect(f, contains('più vicina della precedente'));
    expect(f, contains('Caldo'));
    expect(f, contains('Nuovo record'));
  });

  testWidgets('partita leggibile con VoiceOver e ultima parola sotto l\'orbe', (tester) async {
    final semantica = tester.ensureSemantics();
    final annunci = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (m) async {
      final mappa = m as Map;
      if (mappa['type'] == 'announce') annunci.add((mappa['data'] as Map)['message'] as String);
      return null;
    });
    final dir = Directory.systemTemp.createTempSync('voiceover');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dir.path);
    SharedPreferences.setMockInitialValues({'avvio_logo_visto': true});
    final g = (await tester.runAsync(Gioco.carica))!;
    final e = g.catalogo.base.first;
    // due parole conosciute e diverse dalla soluzione, la seconda più lontana della prima
    final candidati = [
      for (final w in g.catalogo.base.skip(1).map((x) => x.parola))
        if (w != e.parola && RegExp(r'^[a-z]+$').hasMatch(w) && g.sasd.valuta(e, w).percentuale != null) w
    ].take(12).toList()
      ..sort((a, b) => g.sasd.valuta(e, b).percentuale!.compareTo(g.sasd.valuta(e, a).percentuale!));
    final vicina = candidati.first, lontana = candidati.last;

    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: PortaMotore(
        child: SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, titolo: 'PROVA'))));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.bySemanticsLabel(tr('Affinità: nessuna parola provata')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'scopert[oi] su')), findsOneWidget);

    await _scrivi(tester, vicina);
    final pVicina = g.sasd.valuta(e, vicina).percentuale!;
    expect(annunci.last, startsWith('$vicina, ${formattaPct(pVicina)}'));
    expect(find.bySemanticsLabel(RegExp('^Affinità migliore: $vicina')), findsOneWidget);

    await tester.pump(const Duration(seconds: 4)); // finisce il «+punti» del record
    await _scrivi(tester, lontana);
    expect(annunci.last, contains('più lontana della precedente'));
    // l'orbe resta sul record; nella fila delle parole l'ultima ha la freccia in giù e il numero
    expect(find.bySemanticsLabel(RegExp('^Affinità migliore: $vicina')), findsOneWidget);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);
    expect(find.text(Lingua.decimale(g.sasd.valuta(e, lontana).percentuale!, 2)), findsOneWidget);

    // campo della parola: etichetta e valore
    await tester.tap(find.descendant(of: find.byType(Tastiera), matching: find.text('a')).first, warnIfMissed: false);
    await tester.pump();
    expect(tester.getSemantics(find.bySemanticsLabel(tr('Parola scritta'))), matchesSemantics(label: tr('Parola scritta'), value: 'a'));

    // le lettere accentate sono azioni del tasto «e» (in italiano è, é)
    final e1 = tester.getSemantics(find.descendant(of: find.byType(Tastiera), matching: find.bySemanticsLabel('e')).first);
    final azioni = e1.getSemanticsData().customSemanticsActionIds ?? const [];
    final etichette = [for (final id in azioni) CustomSemanticsAction.getAction(id)?.label];
    expect(etichette, containsAll(['è', 'é']));

    await _scrivi(tester, e.parola);
    await tester.pump(const Duration(seconds: 2));
    expect(annunci, contains(tr('Trovata! La parola era {parola}', {'parola': e.parola})));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
    semantica.dispose();
  });
}
