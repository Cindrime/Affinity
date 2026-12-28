import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/copertina_caso.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:affinity/main.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (famiglia, file) in [
      ('AffinitySans', 'DMSans'),
      ('AffinitySerif', 'CormorantGaramond')
    ]) {
      await (FontLoader(famiglia)
            ..addFont(rootBundle.load('assets/caratteri/$file.ttf')))
          .load();
    }
  });

  testWidgets('Detective dalla libreria alla soluzione con movente', (t) async {
    final casi = jsonDecode(File('../../contenuti/casi-lingue.json').readAsStringSync()) as List;
    final caso = casi.firstWhere((c) => c['lingua'] == 'en') as Map;
    caso['id'] = 'caso-1';
    // Versione di sola lettura con parole già rivelate. Le scelte sugli
    // indizi, l’accusa e il movente usano il caso esistente per intero.
    final capitoli = caso['capitoli'] as List;
    for (final c in capitoli) {
      c['testo'] = (c['testo'] as String).replaceAll('___', c.remove('parola') ?? '');
    }
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (req.url.path != '/api/casi') return http.Response('{}', 404);
      return http.Response.bytes(utf8.encode(jsonEncode({'casi': [caso]})), 200);
    }));
    final precedente = Gioco.statoMotore.value;
    addTearDown(() => Gioco.statoMotore.value = precedente);
    await t.runAsync(() => Lingua.scegli('en'));
    Gioco.statoMotore.value = null;
    t.view.physicalSize = const Size(820, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
    await t.pump();
    t.state<NavigatorState>(find.byType(Navigator)).push(PageRouteBuilder<void>(
      pageBuilder: (_, a, b) => SchermataDetective(gioco: g),
    ));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    Future<void> tocca(Finder f) async {
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    for (final misura in [const Size(320, 568), const Size(568, 320), const Size(820, 1600)]) {
      t.view.physicalSize = misura;
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.ensureVisible(find.byType(LibroCaso));
      await t.pump();
      expect(find.byType(LibroCaso).hitTestable(), findsOneWidget);
    }
    t.platformDispatcher.clearTextScaleFactorTestValue();
    await t.pump();
    await tocca(find.byType(LibroCaso));
    for (final capitolo in capitoli) {
      await t.scrollUntilVisible(find.text(tr('Indizi del capitolo')), 300,
          scrollable: find.byType(Scrollable).first);
      final indizi = capitolo['indizi'] as List;
      for (var i = 0; i < indizi.length; i++) {
        final indizio = indizi[i];
        expect(find.text(indizio['testo']), findsOneWidget);
        final carta = find.byKey(ValueKey('indizio-${capitoli.indexOf(capitolo)}-$i'));
        expect(find.descendant(of: carta, matching: find.text(indizio['testo'])), findsOneWidget);
        await tocca(find.descendant(of: carta,
            matching: find.text(tr(indizio['vero'] ? 'Tieni' : 'Scarta'))));
      }
      await tocca(find.text(tr(capitolo == capitoli.last
          ? 'Unisci gli indizi' : 'Capitolo successivo')));
    }
    expect(find.text(tr('Il grande indizio')), findsOneWidget);
    await tocca(find.text(tr('Concludi il caso')));
    await tocca(find.text(caso['colpevole']));
    expect(find.text(tr('Quale movente ti sembra più plausibile?')), findsOneWidget);
    await tocca(find.text(tr('Cambia ipotesi')));
    await tocca(find.text(caso['colpevole']));
    await tocca(find.text(caso['movente']));
    expect(find.text(tr('Caso risolto!')), findsNothing);
    expect(find.text(tr('Confermi l’accusa?')), findsOneWidget);
    await tocca(find.text(tr('Conferma')));
    expect(find.text(tr('Caso risolto!')), findsOneWidget);
    expect(find.text(tr('Hai indovinato anche il movente.')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
