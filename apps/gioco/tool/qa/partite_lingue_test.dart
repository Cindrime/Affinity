import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/schermate/rivali.dart';
import 'package:affinity/schermate/sblocco_classica.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:affinity/schermate/espansioni.dart';
import 'package:affinity/widget/figura_atlante.dart';
import 'package:affinity/schermate/avventura_espansione.dart';
import 'package:affinity/schermate/progetto_avventura.dart';
import 'package:affinity/schermate/revisione_cieca.dart';
import 'package:affinity/schermate/fine.dart';
import 'dart:io';
import 'dart:math' as math;

import 'package:affinity/widget/tastiera.dart';
import 'package:affinity/schermate/allenamento_temi.dart';
import 'dart:typed_data';
import 'package:affinity/schermate/partita.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/disponibilita_aethra.dart';
import 'package:affinity/servizi/creazioni.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:affinity/schermate/admin.dart';
import 'package:affinity/schermate/altre_modalita.dart';
import 'package:affinity/schermate/amici.dart';
import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/categorie.dart';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/schermate/competizioni_hub.dart';
import 'package:affinity/schermate/costellazione_personale.dart';
import 'package:affinity/schermate/crediti.dart';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/schermate/diario.dart';
import 'package:affinity/schermate/filo.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/schermate/infinito.dart';
import 'package:affinity/schermate/intro.dart';
import 'package:affinity/schermate/lega.dart';
import 'package:affinity/schermate/mappa.dart';
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/modalita_hub.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/online.dart';
import 'package:affinity/schermate/parla_aethra.dart';
import 'package:affinity/schermate/party.dart';
import 'package:affinity/schermate/party_hub.dart';
import 'package:affinity/schermate/posta.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/schermate/prova.dart';
import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/schermate/sociale.dart';
import 'package:affinity/schermate/stagione.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/schermate/studio_vfx.dart';
import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/schermate/tutorial.dart';
import 'package:affinity/servizi/lingua.dart';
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


// Solo enigmi già gratuiti del catalogo: nessun contenuto editoriale a pagamento.
Map<String, dynamic> avventuraProva(Gioco g, int esplorate) {
  final e = g.catalogo.base.take(10).toList();
  final a = {'versione': 1, 'scena': 'osservatorio',
    'prologo': 'Dati dimostrativi · Un osservatorio silenzioso attende che le sue stelle tornino a brillare. Ogni parola ritrovata riaccende una parte del cielo.',
    'epilogo': 'Il cielo dell’osservatorio risplende di nuovo.', 'premio': 'Ricordo del cielo ritrovato',
    'capitoli': [for (var c = 0; c < 2; c++) {'titolo': c == 0 ? 'I · La porta delle stelle' : 'II · Il cielo ritrovato', 'tappe': e.skip(c * 5).take(5).map((e) => e.id).toList()}],
    'tappe': [for (var i = 0; i < e.length; i++) {'enigma': e[i].id, 'titolo': 'Scoperta ${i + 1}', 'prima': 'Una traccia attende una parola.', 'dopo': 'Una nuova luce compare nel cielo.'}]};
  return {'id': 'demo-galleria', 'titolo': 'Il cielo ritrovato', 'stato': 'bozza', 'avventura': a,
    'progresso': {'esplorate': e.take(esplorate).map((e) => e.id).toList(), 'risolte': e.take(esplorate > 0 ? esplorate - 1 : 0).map((e) => e.id).toList(), 'premio': false}};
}

Map<String, dynamic> episodioStorie(Gioco g, {bool possiede = true, bool demoGiocata = false, int lette = 5}) {
  final originale = avventuraProva(g, lette), a = originale['avventura'], e = g.catalogo.base.take(10).toList();
  return {'titolo': originale['titolo'], 'id': originale['id'], 'possiede': possiede,
    'taglia': 'medio', 'stato': possiede ? 'ritirato' : 'pronto', 'prezzoMonete': 280,
    'numeroEnigmi': 10, 'racconto': {'scena':'osservatorio', 'premio':a['premio'], 'prologo':a['prologo'],
      'capitoli':[for(final c in a['capitoli']) {'titolo': c['titolo'], 'tappe':5}]},
    'demo': {...e.first.toJson(), 'prima': 'Una debole luce arriva dalla cupola.', 'dopo': 'Una luce risponde oltre le montagne.'},
    'demoGiocata': demoGiocata, 'enigmi': [if (possiede) for (final x in e) x.toJson()],
    if (possiede) ...{'avventura': a, 'progresso': originale['progresso']}};
}


// Controllo delle schermate in ogni lingua: cerca testi che escono dai bordi
// (overflow) e salva una foto per schermata in tool/lingue/foto/<lingua>/.
// Uso: AFFINITY_LINGUA=en flutter test --update-goldens tool/lingue/schermate_lingue_test.dart
// AFFINITY_SCHERMO=compatto prova lo schermo piccolo (320 punti, iPhone SE prima serie).


// QA dicembre 2026: un «giocatore finto» gioca davvero le modalità in tutte e 6 le lingue,
// con il motore caldo/freddo della lingua già sul telefono (come dopo il primo avvio).
// Scrive con la tastiera del gioco, tocca le scelte e i pulsanti, arriva alla fine e
// controlla che non resti italiano a schermo e che non ci siano errori.
// Uso: flutter test tool/qa/partite_lingue_test.dart  → tool/qa/partite/rapporto.txt
const _lingue = ['it', 'en', 'es', 'pt', 'fr', 'de'];
final _testiLingua = <String, Map<String, String>>{};
final _giochi = <String, Gioco>{};
// nessuna chiamata al server vero: ogni richiesta risponde «non trovato»
final _finto = MockClient((r) async => http.Response('{}', 404));

Set<String> _testiVisibili(WidgetTester tester) {
  final out = <String>{};
  for (final w in tester.allWidgets) {
    String? t;
    if (w is Text) t = w.data ?? w.textSpan?.toPlainText();
    if (w is RichText) t = w.text.toPlainText();
    if (t != null && t.trim().isNotEmpty) out.add(t.trim());
  }
  return out;
}

// parole italiane che in una frase straniera non dovrebbero mai comparire
final _italiano = RegExp(r"\b(il|della|delle|degli|sono|hai|ancora|parole|parola|monete|indizio|indizi|trovata|giorno|giorni|questa|questo|anche|più|perché|così|tocca|scegli|vinto|perso|punti|stelle|partita|risposta|tentativi|prossimo|altre|ciò|cosa)\b", caseSensitive: false);

List<String> _sospetti(String lingua, Set<String> testi, Set<String> giocate) {
  if (lingua == 'it') return const [];
  final tr = _testiLingua[lingua]!;
  final out = <String>[];
  for (final t in testi) {
    if (giocate.contains(t.toLowerCase())) continue;
    final chiave = tr[t];
    if (chiave != null && chiave != t) { out.add('NON TRADOTTO: $t'); continue; }
    final m = _italiano.allMatches(t).map((m) => m.group(0)!.toLowerCase()).toSet();
    if (m.length >= 2 || (m.isNotEmpty && t.split(' ').length <= 3)) out.add('ITALIANO? $t');
  }
  return out;
}

Future<void> _scrivi(WidgetTester tester, String parola) async {
  final t = tester.widget<Tastiera>(find.byType(Tastiera).first);
  for (final c in parola.split('')) { t.onLettera(c); }
  await tester.pump(const Duration(milliseconds: 50));
  tester.widget<Tastiera>(find.byType(Tastiera).first).onInvio();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  final rapporto = <String>[];
  setUpAll(() async {
    for (final l in _lingue.skip(1)) {
      final m = jsonDecode(File('assets/lingue/$l.json').readAsStringSync()) as Map<String, dynamic>;
      _testiLingua[l] = {for (final e in m.entries) if (!e.key.startsWith('@') && e.value is String && (e.value as String).isNotEmpty) e.key: e.value as String};
    }
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
  });
  tearDownAll(() {
    File('tool/qa/partite/rapporto.txt')..createSync(recursive: true)..writeAsStringSync('${rapporto.join('\n')}\n');
  });

  // modalità → come si gioca (passi del giocatore finto)
  final modi = <String, Widget Function(Gioco)>{
    'Intruso': (g) => SchermataIntruso(gioco: g),
    'Ordina': (g) => SchermataOrdina(gioco: g),
    'Ponte': (g) => SchermataPonte(gioco: g),
    'Catena': (g) => SchermataCatena(gioco: g),
    'Svela': (g) => SchermataSvela(gioco: g),
    'Al contrario': (g) => SchermataContrario(gioco: g),
    'Allenamento': (g) => SchermataAllenamento(gioco: g),
    'Classica': (g) => SchermataPartita(gioco: g, enigma: g.catalogo.base.first, modo: Modo.classic),
  };
  for (final modo in modi.entries) {
    for (final lingua in _lingue) {
      testWidgets('${modo.key} [$lingua]', (tester) => http.runWithClient(() async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        if (!_giochi.containsKey(lingua)) {
          final casa = Directory.systemTemp.createTempSync('affinity-qa-$lingua');
          PathProviderPlatform.instance = _Percorsi(casa.path);
          if (lingua != 'it') {
            final d = Directory('${casa.path}/gioco/motore-v1/$lingua')..createSync(recursive: true);
            for (final f in ['vocabolario.txt', 'vettori.bin']) {
              File('../../data/motore/$lingua/$f').copySync('${d.path}/$f');
            }
          }
          SharedPreferences.setMockInitialValues({'affinity-percorso-ospite-solo': 10, 'affinity-percorso-ospite-vittorie': 10, 'allusive-lingua': lingua});
          Lingua.perProve(lingua, lingua == 'it' ? const {} : _testiLingua[lingua]!);
          await tester.runAsync(() async { _giochi[lingua] = await Gioco.carica(); });
        }
        Lingua.perProve(lingua, lingua == 'it' ? const {} : _testiLingua[lingua]!);
        final g = _giochi[lingua]!;
        final motore = g.linguaMotore;
        final parole = [for (final e in g.catalogo.liberi) if (!e.parola.contains(' ')) e.parola]..shuffle(math.Random(7));
        final giocate = <String>{...parole.map((p) => p.toLowerCase()), ...g.catalogo.base.map((e) => e.parola.toLowerCase())};
        final monetePrima = g.progressi.monete;
        final errori = <String>[];
        final originale = FlutterError.onError;
        FlutterError.onError = (d) { final t = d.exceptionAsString().split('\n').first; if (!t.contains('overflowed')) errori.add(t); };
        final visti = <String>{};
        var passi = 0, fine = false;
        try {
          await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: temaAffinity, home: modo.value(g)));
          await tester.pump(const Duration(milliseconds: 600));
          final basta = tr('Basta così');
          for (; passi < 60 && !fine; passi++) {
            visti.addAll(_testiVisibili(tester));
            if (find.text(basta).evaluate().isNotEmpty) { fine = true; break; }
            if (modo.key == 'Classica' && find.byType(Tastiera).evaluate().isNotEmpty) {
              await _scrivi(tester, passi < 3 ? parole[passi] : g.catalogo.base.first.parola);
            } else if (modo.key == 'Intruso' && find.byType(InkWell).evaluate().length >= 5) {
              await tester.tap(find.descendant(of: find.byType(Material), matching: find.byType(InkWell)).at(1), warnIfMissed: false);
              await tester.pump(const Duration(milliseconds: 1500));
            } else if (find.byType(Tastiera).evaluate().isNotEmpty) {
              await _scrivi(tester, parole[passi % parole.length]);
              await tester.pump(const Duration(seconds: 2));
            } else if (find.byType(PulsanteOro).evaluate().isNotEmpty) {
              await tester.tap(find.byType(PulsanteOro).first, warnIfMissed: false);
              await tester.pump(const Duration(milliseconds: 900));
            } else {
              await tester.pump(const Duration(seconds: 3));
            }
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
            await tester.pump(const Duration(milliseconds: 400));
          }
          visti.addAll(_testiVisibili(tester));
        } finally {
          FlutterError.onError = originale;
        }
        final sospetti = _sospetti(lingua, visti, giocate);
        rapporto.add('${modo.key} [$lingua] motore=$motore passi=$passi fine=$fine monete ${monetePrima}→${g.progressi.monete}'
            '${errori.isEmpty ? '' : '\n  ERRORI: ${errori.toSet().join(' | ')}'}'
            '${sospetti.isEmpty ? '' : '\n  ${sospetti.join('\n  ')}'}');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
        expect(errori, isEmpty, reason: 'errori durante la partita');
        expect(motore, lingua, reason: 'caldo/freddo con il motore di un\'altra lingua');
      }, () => _finto));
    }
  }
}
