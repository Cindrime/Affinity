// Anteprime del coach personale (13/12/2026), formato iPhone 14 Pro Max.
// flutter test --update-goldens tool/coach/foto_coach_test.dart  → tool/coach/foto/*.png (non si committano)
import 'dart:io';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/servizi/coach.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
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

Future<void> _font(String famiglia, List<String> file) async {
  final l = FontLoader(famiglia);
  var n = 0;
  for (final f in file) {
    final x = File(f);
    if (x.existsSync()) {
      l.addFont(Future.value(ByteData.view(x.readAsBytesSync().buffer)));
      n++;
    }
  }
  if (n > 0) await l.load();
}

void main() {
  setUpAll(() async {
    final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Italic.ttf'].map((f) => '$d/$f').toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
  });

  Future<Gioco> prepara(WidgetTester tester, Map<String, Object> prefs) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('coach').path);
    SharedPreferences.setMockInitialValues(prefs);
    Lingua.perProve('it', const {});
    final g = (await tester.runAsync(Gioco.carica))!;
    await tester.runAsync(CoachGioco.carica);
    return g;
  }

  Future<void> immagini(WidgetTester tester) async {
    final ctx = tester.element(find.byType(Scaffold).first);
    await tester.runAsync(() async {
      await precacheImage(const AssetImage(kImgSfondo), ctx);
      for (final p in ['nova', 'atlas', 'loki', 'nyx', 'echo']) {
        for (final x in ['base', 'parla']) {
          await precacheImage(AssetImage(kImgPersonaggio(p, x)), ctx);
        }
      }
      for (final a in ['carte', 'osservatorio', 'atlante', 'trofei', 'avatar', 'passaporto']) {
        await precacheImage(AssetImage(kImgArte(a)), ctx);
      }
    });
    await tester.pump();
  }

  Future<void> foto(String nome) => expectLater(find.byType(MaterialApp), matchesGoldenFile('foto/$nome.png'));

  const progressi = '{"risolti":["a","b","c","d","e","f","g","h","i","j","k","l"],"partite":40,"vittorie":30,"tentativi":240,"indizi":36,'
      '"serie":6,"record":9,"monete":340,"nome":"Andrei"}';

  for (final lingua in ['it', 'en']) {
    testWidgets('fine partita con il coach ($lingua)', (tester) async {
      final g = await prepara(tester, {'affinity-progressi-v1': progressi});
      if (lingua != 'it') await tester.runAsync(() => Lingua.scegli(lingua));
      final e = g.catalogo.base.first;
      final prima = CoachGioco.profilo(g, e, Modo.classic);
      final p = Partita(e, g.sasd);
      while (p.indiziVisibili < 4 && p.indiziVisibili < p.indiziTotali) {
        p.mostraIndizio();
      }
      p.prova(e.parola);
      final finto = ProfiloCoach(partite: prima.partite, vittorie: prima.vittorie, risolti: prima.risolti, mediaTentativi: 8, mediaIndizi: 1.2);
      await tester.runAsync(() => CoachGioco.preparaFinale(g, p, finto, const Ricompensa()));
      await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: Builder(builder: (context) => Scaffold(body: Center(
          child: TextButton(onPressed: () => mostraFineGioco(context, p, g, const Ricompensa()), child: const Text('apri')))))));
      await immagini(tester);
      await tester.tap(find.text('apri'));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(CoachGioco.finaleDi(p), isNotNull);
      await foto('fine_coach_$lingua');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 2));
    });
  }

  testWidgets('apertura: ritorno dopo 5 giorni', (tester) async {
    final g = await prepara(tester, {'affinity-progressi-v1': progressi, CoachGioco.chiaveCoach: 'loki', CoachGioco.chiaveFascia: '25-34'});
    final cinque = DateTime.now().subtract(const Duration(days: 5)).toIso8601String().substring(0, 16);
    g.progressi.storico = [{'id': 'x', 'p': 'faro', 'r': true, 'i': 1, 't': 4, 's': 60, 'm': 'classic', 'q': cinque, 'b': 100}];
    final e = g.catalogo.base.firstWhere((x) => Personaggio.specialista(g.temaDi(x), 12) == null, orElse: () => g.catalogo.base.first);
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, titolo: 'CLASSICA')));
    await immagini(tester);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await foto('apertura_ritorno_loki');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('impostazioni: tono di Loki', (tester) async {
    final g = await prepara(tester, {'affinity-progressi-v1': progressi, CoachGioco.chiaveFascia: '14-17'});
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataImpostazioni(gioco: g)));
    await immagini(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(find.text('Tono di Loki'), 300, scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Scherzoso'), findsOneWidget);
    await foto('impostazioni_tono_loki');
  });

  testWidgets('profilo: il tuo coach', (tester) async {
    final g = await prepara(tester, {'affinity-progressi-v1': progressi, CoachGioco.chiaveCoach: 'atlas'});
    // assets/grafica/arte/profilo.webp manca nel repo (non dipende dal coach): l'errore dell'immagine non conta qui
    final prima = FlutterError.onError;
    FlutterError.onError = (d) => d.library == 'image resource service' ? null : prima?.call(d);
    addTearDown(() => FlutterError.onError = prima);
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataProfilo(gioco: g)));
    await immagini(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Collezione'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(find.text('Il tuo coach'), 300, scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -350));
    await tester.pump(const Duration(milliseconds: 500));
    await foto('profilo_il_tuo_coach');
  });
}
