// Foto per la scheda dell'App Store, nella lingua scelta, in formato iPhone 6,9" (1320×2868).
// Uso (una lingua alla volta):
//   AFFINITY_LINGUA=en flutter test --update-goldens tool/store/foto_store_test.dart
// Con AFFINITY_VIDEO=1 fa invece i fotogrammi del video di anteprima (886×1920) in tool/store/video/<xx>/,
// poi tool/store/video_store.py li monta in app_store/anteprime/<locale>.mp4.
// Con anche AFFINITY_NATALE=1 la Home passa al tema di Natale (neve e luci del tema vero)
// e i fotogrammi vanno in tool/store/video_natale/<xx>/ (→ app_store/anteprime/natale/<locale>.mp4).
// Le immagini FLUX del tema (le stesse che il server manda ai telefoni) si danno con
// AFFINITY_TEMA_DIR=<cartella con scena_osservatorio.webp, scena_anfiteatro.webp, medaglione_*.webp>.
// Poi tool/store/impagina_store.py aggiunge sopra a ogni foto la frase della scheda.
// Il motore caldo/freddo della lingua si prende da data/motore/<xx> (lo stesso che l'app scarica).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:affinity/schermate/altre_modalita.dart';
import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/competizioni_hub.dart';
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/schermate/online.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/party_hub.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/tema_festa.dart';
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

/// Tentativi mostrati nella partita (parole comuni, presenti nel vocabolario di ogni lingua).
const _tentativi = {
  'it': ['fuoco', 'cera', 'lampada'],
  'en': ['fire', 'wax', 'lamp'],
  'es': ['fuego', 'cera', 'luz'],
  'pt': ['fogo', 'cera', 'luz'],
  'fr': ['feu', 'cire', 'lampe'],
  'de': ['feuer', 'wachs', 'lampe'],
};

/// Classifica di esempio (stessa forma della risposta /api/acc/classifica): 6 lingue, una sola classifica.
const _classifica = {
  'tipo': 'duelli',
  'ambito': 'tutti',
  'totale': 4812,
  'mia': {'pos': 7, 'valore': 1712},
  'classifica': [
    {'pos': 1, 'nick': 'marie.lyon', 'valore': 2140, 'lingua': 'fr', 'sigla': 'LUX'},
    {'pos': 2, 'nick': 'jonas_k', 'valore': 2096, 'lingua': 'de', 'sigla': ''},
    {'pos': 3, 'nick': 'giulia.rm', 'valore': 2051, 'lingua': 'it', 'sigla': 'ORB'},
    {'pos': 4, 'nick': 'lucas_sp', 'valore': 1987, 'lingua': 'pt', 'sigla': ''},
    {'pos': 5, 'nick': 'emma_words', 'valore': 1903, 'lingua': 'en', 'sigla': 'NOVA'},
    {'pos': 6, 'nick': 'sofia.mx', 'valore': 1844, 'lingua': 'es', 'sigla': ''},
    {'pos': 7, 'nick': 'Andrei', 'valore': 1712, 'lingua': 'it', 'io': true, 'sigla': 'ORB'},
    {'pos': 8, 'nick': 'oliver.b', 'valore': 1688, 'lingua': 'en', 'sigla': ''},
    {'pos': 9, 'nick': 'camille_r', 'valore': 1640, 'lingua': 'fr', 'sigla': ''},
    {'pos': 10, 'nick': 'mateo_b', 'valore': 1611, 'lingua': 'es', 'sigla': 'LUX'},
    {'pos': 11, 'nick': 'lena.hh', 'valore': 1590, 'lingua': 'de', 'sigla': ''},
    {'pos': 12, 'nick': 'ana.rio', 'valore': 1552, 'lingua': 'pt', 'sigla': ''},
  ],
};

void main() {
  final lingua = Platform.environment['AFFINITY_LINGUA'] ?? 'it';
  final video = Platform.environment['AFFINITY_VIDEO'] == '1';
  final natale = video && Platform.environment['AFFINITY_NATALE'] == '1';
  final cartellaVideo = natale ? 'video_natale' : 'video';
  setUpAll(() async {
    if (lingua != 'it') {
      final m = jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync()) as Map<String, dynamic>;
      Lingua.perProve(lingua, {for (final e in m.entries) if (e.value is String && (e.value as String).isNotEmpty) e.key: e.value as String});
    }
    final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Italic.ttf', 'Roboto-Light.ttf', 'Roboto-Black.ttf'].map((f) => '$d/$f').followedBy(['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']).toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
    await _font('Noto Color Emoji', ['/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf']);
    await _font('Georgia', ['/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf']);
  });

  testWidgets('foto store $lingua', (tester) async {
    // 440×956 punti a 3x = 1320×2868, il formato 6,9" che l'App Store chiede
    // video: 443×960 punti a 2x = 886×1920, il formato delle anteprime 6,9"
    tester.view.physicalSize = video ? const Size(886, 1920) : const Size(1320, 2868);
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
              '"perfetti":2,"serie":5,"record":7,"monete":1340,"nome":"Andrei","cornice":"corona","titolo":"Mente brillante",'
              '"ritratto":"ritratto_studio_01","gettoni":4,"scudi":1,"accessoUltimo":"${Progressi.giorno(DateTime.now())}","accessoSerie":5,"posseduti":["aurora","brillante","corona","ritratto_nova"],"ultime":["faro","bicchiere","ombrello","chiave","orologio","ponte","candela"]}',
    });

    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    Lingua.codice.value = lingua;
    g.catalogo.usaLingua(lingua);
    if (lingua != 'it') {
      // motore caldo/freddo della lingua (lo stesso file che l'app scarica dal server)
      await tester.runAsync(() async {
        final voc = File('../../data/motore/$lingua/vocabolario.txt').readAsStringSync();
        final vet = File('../../data/motore/$lingua/vettori.bin').readAsBytesSync();
        g.sasd = Sasd.daDati(vocabolario: voc, vettori: vet);
        g.linguaMotore = lingua;
      });
    }

    Future<void> aspetta([int ms = 600]) async {
      await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
      await tester.pump(const Duration(milliseconds: 950));
    }

    Future<void> immagini() async {
      final ctx = tester.element(find.byType(Scaffold).first);
      await tester.runAsync(() async {
        await precacheImage(const AssetImage(kImgSfondo), ctx);
        for (final a in ['carte', 'avventura', 'arena', 'castello', 'neurale', 'avatar', 'passaporto', 'trofei']) {
          await precacheImage(AssetImage(kImgArte(a)), ctx);
        }
        for (final p in ['nova', 'atlas', 'loki', 'nyx', 'echo', 'aehtra']) {
          for (final x in ['base', 'parla', 'posa2']) {
            await precacheImage(AssetImage(kImgPersonaggio(p, x)), ctx);
          }
        }
        for (final b in ['classica', 'party', 'impostore', 'telepatia', 'bomba', 'caos', 'finale', 'infinity']) {
          await precacheImage(AssetImage('assets/studio/banner/$b.webp'), ctx);
        }
        for (var i = 1; i <= 30; i++) {
          final n = i.toString().padLeft(2, '0');
          for (final c in ['badge', 'medaglie', 'trofei', 'cornici', 'avatar']) {
            await precacheImage(AssetImage('assets/studio/$c/$n.webp'), ctx);
          }
        }
      });
      await tester.pump();
    }

    // video: ogni fotogramma con quanto resta a schermo (secondi), scritto in durate.txt
    var nFotogramma = 0;
    final durate = <String>[];
    Future<void> fotogramma(double secondi, {String nota = ''}) async {
      if (!video) return;
      final nome = (nFotogramma++).toString().padLeft(4, '0');
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('$cartellaVideo/$lingua/$nome.png'));
      durate.add('$nome $secondi $nota'.trim());
    }

    Future<void> foto(String nome, [double secondi = 1.5]) async {
      if (video) return fotogramma(secondi);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto/$lingua/$nome.png'));
    }

    // video: qualche fotogramma mentre l'animazione va avanti
    Future<void> anima(int n, [int ms = 120]) async {
      if (!video) return;
      for (var i = 0; i < n; i++) {
        await tester.pump(Duration(milliseconds: ms));
        await fotogramma(ms / 1000);
      }
    }
    Future<void> mostra(Widget w) async {
      // app nuova a ogni schermata: niente finestre rimaste aperte da quella prima
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      // come in main.dart: le immagini arrivate dal server (temi delle feste) passano da BundleAspetto
      await tester.pumpWidget(DefaultAssetBundle(
          bundle: BundleAspetto(), child: MaterialApp(debugShowCheckedModeBanner: false, theme: temaAffinity, locale: Lingua.locale, home: w)));
      await tester.pump();
      await immagini();
      await aspetta();
    }

    // 1. partita in corso: alcuni tentativi con la percentuale
    final candela = g.catalogo.base.firstWhere((e) => e.id == 'gen-0081176623181d6a7881').inLingua(lingua);
    await mostra(SchermataPartita(gioco: g, enigma: candela, modo: Modo.classic));
    final invia = Lingua.traduci('Invia');
    await fotogramma(1.6);
    Future<void> scrivi(String parola) async {
      for (final l in parola.split('')) {
        await tester.tap(find.text(l).last);
        await tester.pump();
        await fotogramma(0.14);
      }
      await fotogramma(0.25);
      await tester.tap(find.text(invia).last);
      if (video) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
        await anima(10);
        await fotogramma(0.9);
      } else {
        await aspetta(200);
      }
    }

    final t = _tentativi[lingua]!;
    await scrivi(t[0]);
    await scrivi(t[1]);
    await scrivi(t[2]);
    await tester.pump(const Duration(seconds: 1));
    await foto('1_partita');

    // 2. parola trovata
    final soluzione = candela.parola;
    for (final l in soluzione.split('')) {
      await tester.tap(find.text(l).last);
      await tester.pump();
      await fotogramma(0.14);
    }
    await fotogramma(0.3);
    await tester.runAsync(() => tester.tap(find.text(invia).last));
    final trovata = Lingua.traduci('Hai trovato la parola');
    for (var i = 0; i < 50 && find.text(trovata).evaluate().isEmpty; i++) {
      if (video) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await anima(1);
      } else {
        await aspetta(100);
      }
    }
    await anima(12);
    await tester.pump(const Duration(seconds: 1));
    await foto('2_trovata');
    await tester.pump(const Duration(seconds: 6));

    // video: la Home, e con AFFINITY_NATALE il passaggio al tema di Natale (neve e luci)
    if (video) {
      await mostra(SchermataHome(gioco: g));
      await fotogramma(natale ? 1.3 : 2.0);
      if (natale) {
        // immagini vere del tema di Natale, come arrivano dal server
        final dir = Platform.environment['AFFINITY_TEMA_DIR'];
        final immagini = <String, String>{}, byte = <String, Uint8List>{};
        if (dir != null) {
          for (final f in Directory(dir).listSync().whereType<File>()) {
            final posto = f.uri.pathSegments.last.split('.').first;
            immagini[posto] = TemaFesta.percorso('natale', posto);
            byte[immagini[posto]!] = f.readAsBytesSync();
          }
          AspettoRemoto.imposta(immagini: byte);
        }
        TemaFesta.prova = TemaFesta.diProva(id: 'natale', nome: 'Natale nel cosmo', immagini: immagini);
        await mostra(SchermataHome(gioco: g));
        // il primo fotogramma col tema entra con una dissolvenza circolare dall'orbe (video_store.py)
        await fotogramma(0.07, nota: 'dissolvi');
        await anima(40, 66);
        TemaFesta.prova = null;
        if (dir != null) AspettoRemoto.imposta();
      }
    }

    // 3. la Classificata 1v1 (orbe della Home): giocatori di tutto il mondo, ognuno nella sua lingua
    if (!video) {
      await mostra(SchermataHome(gioco: g));
      await foto('3_classificata');
    }
    // 4. classifica mondiale: giocatori di tutte le lingue nella stessa classifica (bandierina = lingua)
    await mostra(SchermataClassifica(gioco: g, prova: _classifica));
    await foto('4_classifica', 1.8);
    // 5-9. Daily e le altre schermate principali
    await mostra(SchermataAltreModalita(gioco: g));
    await foto('5_daily');
    await mostra(SchermataCompetizioni(gioco: g));
    await foto('6_competizioni');
    await mostra(SchermataPartyHub(gioco: g));
    await foto('7_party');
    if (!video) {
      await mostra(SchermataMinigiochi(gioco: g));
      await foto('8_minigiochi');
      await mostra(SchermataBacheca(gioco: g));
      await foto('9_bacheca');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    if (video) File('tool/store/$cartellaVideo/$lingua/durate.txt').writeAsStringSync('${durate.join('\n')}\n');
  });
}
