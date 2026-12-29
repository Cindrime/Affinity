// Catture della scheda Celestial sui widget Flutter reali. Uso in app_store/celestial/README.md.
import 'package:affinity/schermate/home.dart';
import 'package:affinity/servizi/parere.dart';
import 'package:affinity/widget/scultura_3d.dart';
import 'package:affinity/widget/scrigno_premio_3d.dart';
import 'package:affinity/servizi/catalogo_3d.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/party.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mondi_celestial.dart';
import 'sfide_celestial.dart';

part 'filmato.dart';

class _Percorsi extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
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

/// Tentativi mostrati nella partita (parole comuni, presenti nel vocabolario di ogni lingua).
const _tentativi = {
  'it': ['stella', 'cielo', 'sole'],
  'en': ['star', 'sky', 'sun'],
  'es': ['estrella', 'cielo', 'sol'],
  'pt': ['estrela', 'noite', 'sol'],
  'fr': ['astre', 'ciel', 'soleil'],
  'de': ['stern', 'himmel', 'sonne'],
};

void main() => cattura(Platform.environment['AFFINITY_LINGUA'] ?? 'it');
void cattura(String lingua) {
  setUpAll(() async {
    if (lingua != 'it') {
      final m =
          jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync())
              as Map<String, dynamic>;
      Lingua.perProve(lingua, {
        for (final e in m.entries)
          if (e.value is String && (e.value as String).isNotEmpty)
            e.key: e.value as String
      });
    }
    final d =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    await _font(
        'Roboto',
        [
          'Roboto-Regular.ttf',
          'Roboto-Medium.ttf',
          'Roboto-Bold.ttf',
          'Roboto-Italic.ttf',
          'Roboto-Light.ttf',
          'Roboto-Black.ttf'
        ].map((f) => '$d/$f').followedBy(
            ['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']).toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
    await _font('Noto Color Emoji',
        ['/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf']);
    await _font('Georgia', [
      '/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
    ]);
  });

  testWidgets('foto store $lingua', (tester) async {
    // 440×956 punti a 3x = 1320×2868, il formato 6,9" che l'App Store chiede

    final video = Platform.environment['ALLUSIVE_FILMATO'] == '1';
    tester.view.physicalSize =
        video ? const Size(886, 1920) : const Size(1320, 2868);
    tester.view.devicePixelRatio = video ? 2 : 3;
    addTearDown(tester.view.reset);
    final cartella = Directory.systemTemp.createTempSync('allusive-store');
    PathProviderPlatform.instance = _Percorsi(cartella.path);
    imageCache.maximumSizeBytes = 1 << 30;
    SharedPreferences.setMockInitialValues({
      'affinity-percorso-ospite-solo': 10,
      'affinity-percorso-ospite-vittorie': 10,
      'affinity-progressi-v1':
          '{"risolti":["a","b","c","d","e","f","g","h","i","j","k","l"],"punti":2650,"partite":16,"vittorie":12,"tentativi":61,"indizi":27,'
              '"perfetti":2,"serie":5,"record":7,"monete":1340,"nome":"Elio","cornice":"corona","titolo":"Mente brillante",'
              '"ritratto":"ritratto_studio_01","gettoni":4,"scudi":1,"accessoUltimo":"${Progressi.giorno(DateTime.now())}","accessoSerie":5,"posseduti":["aurora","brillante","corona","ritratto_nova"],"ultime":["faro","bicchiere","ombrello","chiave","orologio","ponte","luna"]}',
    });

    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    Lingua.codice.value = lingua;
    g.catalogo.usaLingua(lingua);
    if (lingua != 'it') {
      // motore caldo/freddo della lingua (lo stesso file che l'app scarica dal server)
      await tester.runAsync(() async {
        final voc = File('../../data/motore/$lingua/vocabolario.txt')
            .readAsStringSync();
        final vet =
            File('../../data/motore/$lingua/vettori.bin').readAsBytesSync();
        g.sasd = Sasd.daDati(vocabolario: voc, vettori: vet);
        g.linguaMotore = lingua;
      });
    }

    final key = GlobalKey();
    Future<void> advance([int ms = 450]) async {
      await tester
          .runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
      await tester.pump(const Duration(milliseconds: 720));
    }

    Future<void> mostra(Widget w) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: DefaultAssetBundle(
              bundle: BundleAspetto(),
              child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: temaAffinity.copyWith(platform: TargetPlatform.iOS),
                  locale: Lingua.locale,
                  supportedLocales: Lingua.locali,
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  home: w))));
      await tester.pump();
      await advance();
      await advance(230);
      await advance(130);
    }

    Future<void> foto(String nome) async {
      await advance(90);
      await tester.pump();
      expect(find.byType(ErrorWidget), findsNothing);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 3);
        expect(image.width, 1320);
        expect(image.height, 2868);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory('build/celestial/$lingua')
          ..createSync(recursive: true);
        File('${dir.path}/$nome.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
      debugPrint('✓ $lingua $nome');
    }

    if (video) {
      await tester.runAsync(GraficaNuova.carica);
      expect(GraficaNuova.c('assets/grafica/ricompense/scrigno_aperto.png'),
          isTrue);
      await filma(tester, key, g, lingua, mostra);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
      cartella.deleteSync(recursive: true);
      return;
    }
    if (Platform.environment['ALLUSIVE_DUELLO'] == '1') {
      await sfideStore(tester, g, mostra, foto, soloDuello: true);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
      cartella.deleteSync(recursive: true);
      return;
    }
    final luna =
        g.catalogo.base.firstWhere((e) => e.id == 'p002').inLingua(lingua);
    await mostra(SchermataPartita(gioco: g, enigma: luna, modo: Modo.classic));
    final invia = Lingua.traduci('Invia');
    Future<void> scrivi(String parola) async {
      for (final ch in parola.split('')) {
        await tester.tap(find.text(ch).last);
        await tester.pump(const Duration(milliseconds: 65));
      }
      await tester.tap(find.text(invia).last);
      await tester.pump();
      await advance(250);
      await advance(80);
    }

    final t = _tentativi[lingua]!;
    await scrivi(t.first);
    await scrivi(t[1]);
    await scrivi(t[2]);
    await foto('01');
    final libro = g.catalogo.base
        .firstWhere((e) => e.id == 'gen-679269248c329deac3c8')
        .inLingua(lingua);
    final partita = Partita(libro, g.sasd);
    const prove = {
      'it': ['carta', 'pagina'],
      'en': ['paper', 'page'],
      'es': ['papel', 'página'],
      'pt': ['papel', 'página'],
      'fr': ['papier', 'page'],
      'de': ['Papier', 'Seite']
    };
    for (final p in [...prove[lingua]!, libro.parola]) {
      partita.prova(p);
    }
    expect(partita.risolta, isTrue);
    await mostra(SchermataPartita(gioco: g, enigma: libro, modo: Modo.classic));
    mostraFineGioco(tester.element(find.byType(SchermataPartita)), partita, g,
        const Ricompensa(esperienza: 24, monete: 12),
        senzaDomande: true, serie: (vittorie: 8, recordPrima: 7, bonus: 0));
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await advance(45);
    }
    await foto('02');
    await sfideStore(tester, g, mostra, foto);
    await mondiStore(tester, g, lingua, mostra, foto);
    await mostra(SchermataParty(gioco: g));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text(Lingua.traduci('Aggiungi giocatore')));
      await tester.pump();
    }
    const amici = ['Mia', 'Leo', 'Luna', 'Alex'];
    for (var i = 0; i < 4; i++) {
      tester.widget<TextField>(find.byType(TextField).at(i)).controller!.text =
          amici[i];
    }
    await advance();
    await foto('08');
    for (final e in g.catalogo.tutti.take(150)) {
      g.progressi.risolti.add(e.id);
    }
    final temi = g.catalogo.tutti
        .map((e) => temaDelCatalogo(g, e) ?? 'Varie')
        .toSet()
        .toList()
      ..sort();
    for (final e
        in g.catalogo.tutti.where((e) => temaDelCatalogo(g, e) == temi.first)) {
      g.progressi.risolti.add(e.id);
    }
    await mostra(SchermataCostellazioni(gioco: g));
    await foto('10');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    cartella.deleteSync(recursive: true);
  }, timeout: const Timeout(Duration(minutes: 12)));
}
