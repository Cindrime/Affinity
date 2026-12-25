// Revisione rapida degli enigmi nell'admin: semaforo, lingue affiancate, «Approva i verdi», una alla volta con Annulla.
// Foto (facoltative): FOTO_ADMIN=1 flutter test --update-goldens test/admin_revisione_test.dart
import 'dart:io';
import 'package:affinity/schermate/admin.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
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

const _deserto = [
  'È un ambiente naturale che si può attraversare a piedi.',
  'Ci vivono piante e animali capaci di resistere a condizioni difficili.',
  'Piove raramente e la vegetazione è molto scarsa.',
  'Il vento vi accumula la sabbia formando dune.',
  'È una vasta regione molto arida, dove l\'acqua scarseggia tutto l\'anno.',
];

List<Map<String, dynamic>> _enigmi() => [
      {
        'id': 'aehtra-1', 'parola': 'deserto', 'stato': 'nuovo', 'creato': '2026-12-06T10:00:00Z', 'indizi': [..._deserto],
        'lingue': {
          'it': {'accettate': ['deserto'], 'indizi': [..._deserto]},
          'en': {'accettate': ['desert'], 'indizi': ['It is a natural place you can cross on foot.', 'Plants and animals there resist harsh conditions.', 'It rarely rains there and plants are scarce.', 'The wind piles up sand into dunes.', 'Like the Sahara desert, it is very dry.']},
          'es': {'accettate': ['desierto'], 'indizi': ['Es un lugar natural.', 'Allí resisten plantas.', 'Llueve muy poco.', 'El viento acumula arena.', 'Es una región muy árida.']},
          'pt': {'accettate': ['deserto'], 'indizi': ['É um lugar natural.', 'Ali vivem plantas.', 'Chove raramente.', 'O vento acumula areia.', 'É uma região muito árida.']},
          'fr': {'accettate': ['désert'], 'indizi': ['C\'est un milieu naturel.', 'Des plantes y vivent.', 'Il y pleut rarement.', 'Le vent y accumule le sable.', 'C\'est une région très aride.']},
          'de': {'accettate': ['Wüste'], 'indizi': ['Es ist ein natürlicher Ort.', 'Dort leben Pflanzen.', 'Es regnet selten.', 'Der Wind häuft Sand an.', 'Es ist eine sehr trockene Region.']},
        },
        'semaforo': {
          'colore': 'rosso', 'punteggio': 60, 'motivi': ['EN indizio 5: contiene la traduzione della parola nascosta in un\'altra lingua'],
          'perIndizio': {'en': {'4': ['contiene la traduzione della parola nascosta in un\'altra lingua']}},
        },
      },
      {
        'id': 'aehtra-2', 'parola': 'faro', 'stato': 'nuovo', 'creato': '2026-12-06T09:00:00Z',
        'indizi': ['Resta sveglio quando tutti dormono.', 'Il mare lo conosce meglio della terra.', 'Gira la testa senza mai muoversi.', 'Sta in alto, dove il vento è più forte.', 'Indica la rotta alle navi con la sua luce.'],
        'semaforo': {'colore': 'verde', 'punteggio': 100, 'motivi': []},
      },
      {
        'id': 'aehtra-3', 'parola': 'chiave', 'stato': 'nuovo', 'creato': '2026-12-06T08:00:00Z',
        'indizi': ['È piccola e spesso sta in tasca.', 'Senza di lei resti fuori.', 'Ha i denti ma non morde.', 'Gira dentro una serratura.', 'Apre porte e lucchetti.'],
        'semaforo': {'colore': 'verde', 'punteggio': 100, 'motivi': []},
      },
      {
        'id': 'aehtra-4', 'parola': 'ombrello', 'stato': 'nuovo', 'creato': '2026-12-06T07:00:00Z',
        'indizi': ['Si apre quando il cielo è scuro.', 'Lo dimentichi sempre in treno.', 'Ha un manico curvo.', 'È fatto di tela tesa.', 'Ti ripara dalla pioggia.'],
        'voti': {'su': 0, 'giu': 3},
        'semaforo': {'colore': 'giallo', 'punteggio': 73, 'motivi': ['ai giocatori non piace (👍 0 · 👎 3)']},
      },
    ];

void main() {
  final foto = Platform.environment['FOTO_ADMIN'] == '1';
  setUpAll(() async {
    if (!foto) return;
    final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'].map((f) => '$d/$f').toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
    await _font('NotoColorEmoji', ['/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf']);
  });

  testWidgets('revisione rapida degli enigmi', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('admin').path);
    SharedPreferences.setMockInitialValues({});
    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    Future<void> scatta(String nome) async {
      if (foto) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_admin/$nome.png'));
    }

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaAffinity,
      home: SchermataAdmin(gioco: g, enigmiProva: _enigmi(), schedaIniziale: 0, dettaglio: true),
    ));
    await tester.pump(const Duration(seconds: 1));

    // le carte coperte (revisione alla cieca) mostrano già il pallino del semaforo; si scoprono togliendo l'interruttore
    expect(find.text('Approva i 2 verdi'), findsOneWidget);
    await tester.tap(find.text('Revisione alla cieca'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Rosso: un errore'), findsOneWidget);
    await scatta('1_coda_semaforo');

    await tester.ensureVisible(find.text('Vedi le 6 lingue affiancate'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Vedi le 6 lingue affiancate'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Like the Sahara desert, it is very dry.'), findsOneWidget);
    await tester.ensureVisible(find.text('Indizio 3'));
    await tester.pump(const Duration(milliseconds: 400));
    await scatta('2_lingue_affiancate');
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 3000));
    await tester.pump(const Duration(milliseconds: 600));

    // «Rifai»: i motivi del semaforo sono già scritti nel motivo per Surrexi
    await tester.ensureVisible(find.widgetWithText(InkWell, 'Rifai').first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(InkWell, 'Rifai').first);
    await tester.pump(const Duration(milliseconds: 600));
    final tutto = find.text("Rifai tutto l'enigma");
    expect(tutto, findsOneWidget);
    await tester.ensureVisible(tutto);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(tutto);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Semaforo: EN indizio 5: contiene la traduzione'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await scatta('4_rifai_motivi_semaforo');
    await tester.tapAt(const Offset(20, 20)); // chiude senza mandare
    await tester.pump(const Duration(milliseconds: 600));

    // una carta alla volta: approva, poi annulla, e la carta torna
    await tester.tap(find.text('Una alla volta'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Enigma 1 di 4'), findsOneWidget);
    await scatta('3_una_alla_volta');
    await tester.tap(find.widgetWithText(InkWell, 'Approva').last);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Enigma 2 di 4'), findsOneWidget);
    await tester.tap(find.widgetWithText(InkWell, 'Annulla'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Enigma 1 di 4'), findsOneWidget);
    // scorrere a destra approva
    await tester.drag(find.byType(Dismissible), const Offset(900, 0));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Enigma 2 di 4'), findsOneWidget);
    await tester.pump(const Duration(seconds: 8)); // la decisione parte da sola dopo qualche secondo
  });

  testWidgets('etichetta delle lingue: quante sono, quali mancano e perché', (tester) async {
    Future<String> testo(Map<String, dynamic> e) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: EtichettaPortata(e: e))));
      return tester.widget<RichText>(find.byType(RichText).first).text.toPlainText();
    }

    Map<String, dynamic> x(String l) => {'accettate': [l], 'indizi': ['1', '2', '3', '4', '5']};
    Map<String, dynamic> lingue(List<String> l) => {for (final k in l) k: x(k)};
    final quattro = await testo({'parola': 'a', 'indizi': ['1'], 'portata': 'internazionale', 'lingue': lingue(['it', 'es', 'fr', 'de']),
      'lingueScartate': {'en': 'solutore: troppo facile, indovina all\'indizio 1'}});
    expect(quattro, contains('4 lingue su 6 🇮🇹 🇪🇸 🇫🇷 🇩🇪'));
    expect(quattro, contains('Mancano: inglese, portoghese'));
    expect(quattro, contains('🇬🇧 solutore: troppo facile'));
    expect(await testo({'lingua': 'en', 'parola': 'a', 'portata': 'internazionale', 'lingue': lingue(['en'])}), contains('Solo in inglese 🇬🇧'));
    expect(await testo({'portata': 'internazionale', 'lingue': lingue(['it', 'en', 'es', 'pt', 'fr', 'de'])}), startsWith('🌍 Internazionale'));
    expect(await testo({'portata': 'pt', 'lingue': lingue(['it', 'pt'])}), startsWith('Solo portoghese'));
    expect(await testo({'id': 'faro', 'portata': 'internazionale'}), startsWith('🌍 Internazionale'), reason: 'catalogo senza traduzioni nel pannello');
  });

  testWidgets('eliminare con un tocco: tre motivi pronti, senza scrivere', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('admin').path);
    SharedPreferences.setMockInitialValues({});
    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataAdmin(gioco: g, enigmiProva: _enigmi(), schedaIniziale: 0, dettaglio: true)));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Revisione alla cieca'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('Elimina').first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Elimina').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    for (final m in ['Troppo facile', 'Sbagliato', 'Brutto']) {
      expect(find.text(m), findsOneWidget);
    }
    await tester.tap(find.text('Troppo facile'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Brutto'), findsNothing);
    expect(find.text('Eliminato. Surrexi ne terrà conto.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });
}
