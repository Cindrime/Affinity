// Schermata del singolo torneo a schede (dicembre 2026): testata con lo stato, schede Gioca /
// Classifica (o Tabellone) / Regole, regole in 4 riquadri tradotti e storia del torneo annullato.
// Con TORNEO_FOTO=/cartella salva anche le foto.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

final _tornei = <String, Map<String, dynamic>>{
  'annullato': {'id': 'annullato', 'formato': 'eliminazione', 'visibilita': 'pubblico', 'capienza': 8, 'posti': 1, 'stato': 'annullato',
    'quota': 50, 'costoCreazione': 20, 'montepremi': 0, 'creatore': 'marco', 'creato': '2026-12-08T17:02:00Z', 'iscrizioniFino': '2026-12-09T17:02:00Z',
    'iscritto': true, 'creatoreIo': false, 'annullato': {'quando': '2026-12-08T17:30:00Z', 'motivo': 'annullato dal creatore', 'da': 'creatore'}},
  'party': {'id': 'party', 'formato': 'punteggio', 'visibilita': 'party', 'capienza': 6, 'posti': 5, 'stato': 'in_corso', 'quota': 0,
    'costoCreazione': 0, 'montepremi': 0, 'creatore': 'giulia', 'iscritto': true, 'enigmiTotali': 5,
    'iscrittiNick': ['giulia', 'prova', 'luca', 'sara', 'ale'],
    'mio': {'punti': 130, 'risolti': 1, 'enigmi': [
      {'indice': 0, 'stato': 'finito', 'soluzione': 'vetro', 'punti': 130, 'tentativi': 0},
      {'indice': 1, 'stato': 'da_aprire'},
    ]}},
  'tabellone': {'id': 'tabellone', 'formato': 'eliminazione', 'visibilita': 'pubblico', 'capienza': 4, 'posti': 4, 'stato': 'in_corso',
    'quota': 40, 'montepremi': 144, 'creatore': 'marco', 'iscritto': false,
    'tabellone': {'sfide': [[
      {'a': 'marco', 'b': 'sara', 'vincitore': 'sara', 'motivo': 'vittorie nella serie', 'limite': 3, 'vinteA': 0, 'vinteB': 2, 'manche': 2},
      {'a': 'luca', 'b': 'ale', 'vincitore': null, 'limite': 3, 'vinteA': 1, 'vinteB': 1, 'manche': 3},
    ]]}},
  'concluso': {'id': 'concluso', 'formato': 'punteggio', 'visibilita': 'pubblico', 'capienza': 4, 'posti': 4, 'stato': 'concluso',
    'quota': 40, 'montepremi': 144, 'creatore': 'marco', 'iscritto': true,
    'risultato': {'classifica': [
      {'nick': 'sara', 'posizione': 1, 'punti': 410, 'premio': 86}, {'nick': 'prova', 'posizione': 2, 'punti': 380, 'premio': 43},
      {'nick': 'luca', 'posizione': 3, 'punti': 220, 'premio': 15}, {'nick': 'ale', 'posizione': 4, 'punti': 90, 'premio': 0},
    ]}},
};

final _server = MockClient((r) async {
  if (r.url.path.endsWith('/torneo-stato')) {
    final id = (jsonDecode(r.body) as Map)['id'];
    return http.Response(jsonEncode({'torneo': _tornei[id], 'regole': ['testo del server in italiano']}), 200,
        headers: {'content-type': 'application/json; charset=utf-8'});
  }
  return http.Response('{}', 200);
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (famiglia, file) in [('AffinitySans', 'DMSans'), ('AffinitySerif', 'CormorantGaramond')]) {
      final font = FontLoader(famiglia)..addFont(rootBundle.load('assets/caratteri/$file.ttf'));
      await font.load();
    }
    // solo per le foto: le icone vere al posto dei quadratini
    final icone = File('${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (Platform.environment['TORNEO_FOTO'] != null && icone.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icone.readAsBytesSync())))).load();
    }
  });

  Future<void> foto(WidgetTester tester, String nome) async {
    final dir = Platform.environment['TORNEO_FOTO'];
    if (dir == null) return;
    await tester.runAsync(() async {
      // le immagini di sfondo si decodificano fuori dal tempo finto dei test
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('foto')));
      final img = await b.toImage(pixelRatio: 2);
      final dati = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/$nome.png').writeAsBytesSync(dati!.buffer.asUint8List());
    });
  }

  Future<void> apri(WidgetTester tester, String id, {String lingua = 'it'}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('torneo-schede');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dir.path);
    SharedPreferences.setMockInitialValues({'allusive-lingua': lingua, 'affinity-account-v1': jsonEncode({'token': 'prova', 'nick': 'prova'})});
    final testi = lingua == 'it' ? const <String, String>{} : {
      for (final e in (jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync()) as Map<String, dynamic>).entries)
        if (e.value is String && (e.value as String).isNotEmpty) e.key: e.value as String};
    final g = (await tester.runAsync(() => http.runWithClient(Gioco.carica, () => _server)))!;
    Lingua.perProve(lingua, testi);
    await tester.pumpWidget(RepaintBoundary(key: const ValueKey('foto'),
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: temaAffinity, home: SchermataTorneoOnline(gioco: g, id: id))));
    await tester.runAsync(() => http.runWithClient(() => Future<void>.delayed(const Duration(milliseconds: 400)), () => _server));
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> tocca(WidgetTester tester, Finder f) async {
    await tester.tap(f);
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('Annullato: la storia passo per passo, niente schede', (tester) => http.runWithClient(() async {
    await apri(tester, 'annullato');
    expect(find.text('Torneo a eliminazione'), findsOneWidget);
    expect(find.text('Annullato dal creatore'), findsOneWidget);
    expect(find.text('1 iscritto su 8'), findsOneWidget);
    expect(find.text('Monete restituite'), findsOneWidget);
    expect(find.text('Torna ai tornei'), findsOneWidget);
    expect(find.text('Togli dall’elenco'), findsOneWidget);
    expect(find.text('Regole'), findsNothing);
    await foto(tester, '3_annullato');
    await tester.pumpWidget(const SizedBox());
  }, () => _server));

  testWidgets('Party in corso: scheda Gioca, poi Regole con un riquadro aperto', (tester) => http.runWithClient(() async {
    await apri(tester, 'party');
    expect(find.text('Party di @giulia'), findsOneWidget);
    expect(find.text('Enigma 2 di 5'), findsOneWidget);
    expect(find.text('I tuoi punti'), findsOneWidget);
    await foto(tester, '1_gioca');
    await tocca(tester, find.text('Regole'));
    expect(find.text('120 secondi'), findsOneWidget);
    expect(find.text('Solo per gioco'), findsOneWidget);
    expect(find.text('Tocca un riquadro per i dettagli'), findsOneWidget);
    await tocca(tester, find.text('120 secondi'));
    expect(find.textContaining('Quando rientri ritrovi l\'enigma'), findsOneWidget);
    expect(find.text('testo del server in italiano'), findsNothing);
    await foto(tester, '2_regole');
    await tester.pumpWidget(const SizedBox());
  }, () => _server));

  testWidgets('Eliminazione: scheda Tabellone con le sfide', (tester) => http.runWithClient(() async {
    await apri(tester, 'tabellone');
    expect(find.text('Tabellone'), findsOneWidget);
    await tocca(tester, find.text('Tabellone'));
    expect(find.text('Turno 1'), findsOneWidget);
    expect(find.text('0 – 2'), findsOneWidget);
    expect(find.textContaining('vittorie nella serie'), findsOneWidget);
    await tocca(tester, find.text('Regole'));
    expect(find.text('Sfide a serie'), findsOneWidget);
    expect(find.text('Quota e rimborsi'), findsOneWidget);
    await tocca(tester, find.text('Tabellone'));
    await foto(tester, '4_tabellone');
    await tester.pumpWidget(const SizedBox());
  }, () => _server));

  testWidgets('Concluso: podio e posizione', (tester) => http.runWithClient(() async {
    await apri(tester, 'concluso');
    expect(find.text('Torneo concluso'), findsOneWidget);
    expect(find.text('La tua posizione: 2°'), findsOneWidget);
    await foto(tester, '5_concluso');
    await tester.pumpWidget(const SizedBox());
  }, () => _server));

  for (final lingua in ['en', 'es', 'pt', 'fr', 'de']) {
    testWidgets('Regole tradotte [$lingua]', (tester) => http.runWithClient(() async {
      await apri(tester, 'party', lingua: lingua);
      await tocca(tester, find.text(tr('Regole')));
      expect(find.text(tr('Solo per gioco')), findsOneWidget);
      expect(tr('Solo per gioco'), isNot('Solo per gioco'));
      await tocca(tester, find.text(tr('{n} secondi', {'n': 120})));
      await foto(tester, 'regole_$lingua');
      await tester.pumpWidget(const SizedBox());
      Lingua.perProve('it', const {});
    }, () => _server));
  }
}
