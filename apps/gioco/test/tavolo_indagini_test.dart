import 'dart:convert';
import 'dart:io';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/segnalibro_storie.dart';
import 'package:flutter/material.dart';
import 'atlante_viste.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

final saga = jsonDecode(
    File('../../eco/saghe/eredita-del-corvo.json').readAsStringSync());
Map corvo(String lingua) => saga['episodi'][0]['lingue'][lingua];

// Simula la ripresa da una versione pre-taccuino a capitolo già letto.
Future<Gioco> apri(WidgetTester t, String lingua, int n, {Map? ordine}) async {
  final c = corvo(lingua);
  final capitoli = c['capitoli'] as List;
  return apriVista(t, lingua, (g) {
    SegnalibroStorie.scrivi(g, 'indagine', {
      'caso': {
        ...c,
        'id': 'demo',
        'saga': {...c['saga'], 'id': saga['id'], 'episodio': 1, 'totale': 5}
      },
      if (ordine != null) 'ordine': ordine,
      'fase': 'lettura',
      'capitolo': n,
      'trovata': true,
      'scelte': {
        for (final (a, cap) in capitoli.take(n + 1).indexed)
          for (final (b, p) in (cap['indizi'] as List).indexed)
            '$a-$b': p['vero'],
      },
      'scartati': [],
      'tentativi': [],
      'aiutato': List.filled(n + 1, false),
      'moventi': [c['movente'], ...c['moventiFalsi']],
    });
    return SchermataDetective(gioco: g);
  },
      (req) async => req.url.path == '/api/casi'
          ? http.Response('{"casi":[]}', 200)
          : http.Response('{}', 404));
}

Future<void> tocca(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty)
    await t.scrollUntilVisible(f, 200,
        scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(caricaFontViste);
  testWidgets(
      'Fili e note sopravvivono alla riapertura, nessuna prova futura (320x568)',
      (t) async {
    final g = await apri(t, 'de', 0);
    final tavolo = find.byTooltip(tr('Tavolo delle indagini'));
    await tocca(t, tavolo);
    expect(
        t
            .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.chevron_right_rounded))
            .onPressed,
        isNull);
    expect(find.text(corvo('de')['saga']['epilogo']), findsNothing);
    final filo = find.byKey(const ValueKey('filo-0-0'));
    await tocca(t, filo);
    await tocca(t, find.byKey(const ValueKey('sospetto-1')));
    await tocca(t, filo);
    await tocca(t, find.byKey(const ValueKey('nota-0-0')));
    await t.enterText(find.byType(TextFormField), '10:25');
    await tocca(t, find.text(tr('Salva')));
    Map dati() => SegnalibroStorie.leggi(g, 'indagine')['taccuino'];
    expect(dati()['note']['0-0'], '10:25');
    expect(dati()['fili']['0-0'], [0, 1]);
    await tocca(t, find.byTooltip(tr('Indietro')));
    Navigator.of(t.element(find.byType(SchermataDetective))).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => SchermataDetective(gioco: g)));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await tocca(t, tavolo);
    expect(find.text('“10:25”'), findsOneWidget);
    await tocca(t, filo);
    expect(dati()['fili']['0-0'], [1]);
    await tocca(t, find.byKey(const ValueKey('nota-0-0')));
    await tocca(t, find.text(tr('Elimina nota')));
    expect(dati()['note'], isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
  testWidgets('Ordine salvato · la prima prova mantiene numero, scelte e collegamenti',
      (t) async {
    final g = await apri(t, 'it', 0, ordine: {
      'persone': [3, 0, 2, 1],
      'prove': [[2, 0, 1]],
    });
    final tavolo = find.byTooltip(tr('Tavolo delle indagini'));
    await tocca(t, tavolo);
    expect(find.text('Bruno Valli'), findsOneWidget);
    final filo = find.byKey(const ValueKey('filo-0-2'));
    expect(t.getCenter(filo).dx,
        lessThan(t.getCenter(find.byKey(const ValueKey('filo-0-0'))).dx));
    await tocca(t, filo);
    Map dati() => SegnalibroStorie.leggi(g, 'indagine');
    expect(dati()['taccuino']['fili']['0-2'], [3]);
    expect(dati()['ordine']['prove'][0], [2, 0, 1]);
    expect(dati()['scelte']['0-2'], isFalse);
    await tocca(t, find.byTooltip(tr('Indietro')));
    Navigator.of(t.element(find.byType(SchermataDetective))).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => SchermataDetective(gioco: g)));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await tocca(t, tavolo);
    await tocca(t, filo);
    expect(dati()['taccuino']['fili'], isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
  testWidgets('Una prova per più persone e più prove per la stessa persona',
      (t) async {
    final g = await apri(t, 'it', 0);
    t.view.physicalSize = const Size(430, 932);
    t.platformDispatcher.clearTextScaleFactorTestValue();
    await t.pump();
    await tocca(t, find.byTooltip(tr('Tavolo delle indagini')));
    await tocca(t, find.byKey(const ValueKey('filo-0-0')));
    await tocca(t, find.byKey(const ValueKey('sospetto-2')));
    await tocca(t, find.byKey(const ValueKey('filo-0-1')));
    await tocca(t, find.byKey(const ValueKey('sospetto-1')));
    await tocca(t, find.byKey(const ValueKey('filo-0-2')));
    await tocca(t, find.byKey(const ValueKey('filo-0-0')));
    await tocca(t, find.byKey(const ValueKey('nota-0-0')));
    await t.enterText(find.byType(TextFormField), 'Chi aveva il duplicato?');
    await tocca(t, find.text(tr('Salva')));
    await t.pump(const Duration(seconds: 1));
    final dati = SegnalibroStorie.leggi(g, 'indagine')['taccuino'];
    expect(dati['fili'], {
      '0-0': [0, 1],
      '0-1': [2],
      '0-2': [1]
    });
    await t.scrollUntilVisible(find.byIcon(Icons.chevron_left_rounded), -100,
        scrollable: find.byType(Scrollable).first);
    await t.pump();
    await osservaVista(t, 'corvo', 'tavolo');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
  for (final lingua in ['it', 'en', 'pt', 'es', 'de', 'fr']) {
    testWidgets('Il Corvo, ipotesi e risultato dopo l’accusa · $lingua',
        (t) async {
      final g = await apri(t, lingua, 5);
      final c = corvo(lingua);
      t.view.physicalSize = const Size(430, 932);
      t.platformDispatcher.clearTextScaleFactorTestValue();
      await t.pump();
      await tocca(t, find.text(tr('Unisci gli indizi')));
      expect(find.text(tr('Ricostruisci il furto')), findsOneWidget);
      expect(find.text(c['saga']['epilogo']), findsNothing);
      await tocca(t, find.byKey(const ValueKey('pista-3-3')));
      await tocca(t, find.byKey(const ValueKey('pista-5-1')));
      if (lingua == 'it') await osservaVista(t, 'corvo', 'metodo');
      final stato = SegnalibroStorie.leggi(g, 'indagine');
      expect(stato['taccuino']['deduzioni'], {'metodo': '3-3', 'firma': '5-1'});
      await tocca(t, find.text(tr('Unisci gli indizi')));
      await tocca(t, find.text(tr('Concludi il caso')));
      await tocca(t, find.text(c['colpevole']));
      expect(find.text(tr('La tua ricostruzione')), findsNothing);
      await tocca(t, find.text(c['movente']));
      expect(find.text(tr('La tua ricostruzione')), findsNothing);
      expect(find.text(c['saga']['epilogo']), findsNothing);
      expect(SegnalibroStorie.leggi(g, 'indagine')['fase'], 'movente');
      await tocca(t, find.text(tr('Conferma')));
      expect(find.text(tr('Caso risolto!')), findsOneWidget);
      expect(find.text(tr('La tua ricostruzione')), findsOneWidget);
      if (lingua == 'it') {
        await t.ensureVisible(find.text(tr('La tua ricostruzione')));
        await t.pump();
        await osservaVista(t, 'corvo', 'finale');
      }
      final falsa = c['capitoli'][5]['indizi'][1]['testo'];
      expect(find.text(tr('La tua ipotesi · {testo}', {'testo': falsa})),
          findsOneWidget);
      expect(SegnalibroStorie.leggi(g, 'indagine'), isEmpty);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
  testWidgets('Interruttore spento, accesso diretto al grande indizio',
      (t) async {
    final g = await apri(t, 'it', 5);
    AspettoRemoto.imposta(regole: {'funzioni.tavolo_indagini': false});
    addTearDown(() => AspettoRemoto.imposta());
    await tocca(t, find.text(tr('Unisci gli indizi')));
    expect(SegnalibroStorie.leggi(g, 'indagine')['fase'], 'grandeIndizio');
    expect(find.byTooltip(tr('Tavolo delle indagini')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
