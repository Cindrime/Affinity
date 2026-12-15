// Partite vere nelle 5 lingue straniere, come le fa un giocatore (dicembre 2026).
// Build 638: in inglese il caldo/freddo usava le parole italiane (cera, torta, fiamma).
// Qui per ogni lingua: prima apertura con il motore da scaricare (copre l'app finché non è pronto),
// Daily e enigmi di Surrexi solo italiani dal server (non devono uscire), intro e Daily giocati
// con la tastiera del gioco fino alla soluzione.
// Foto: flutter test --update-goldens test/lingue_partita_test.dart (finiscono in test/prove_lingue/).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:affinity/main.dart';
import 'package:affinity/schermate/allenamento.dart' show primoEnigma;
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/porta_motore.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

/// Il Daily di oggi sul server vero il 7/12: enigma di Surrexi SOLO in italiano (nessuna lingua).
const _dailySoloItaliano = {
  'giorno': '2026-12-07',
  'enigma': {
    'id': 'aehtra-247', 'parola': 'matita', 'difficolta': 'easy',
    'indizi': [
      'Quando lavoro lascio una parte di me sul foglio.', 'Con il tempo divento più corta.',
      'Un temperino mi restituisce la punta.', 'Il mio tratto di grafite si cancella con una gomma.',
      'Sono lo strumento da disegno con una mina racchiusa di solito nel legno.',
    ],
  },
};

/// Enigmi di Surrexi approvati: uno solo in italiano, uno in tutte e 6 le lingue.
final _approvati = {
  'enigmi': [
    {'id': 'aehtra-900', 'parola': 'candela', 'indizi': ['Faccio luce.', 'Ho uno stoppino.', 'Mi consumo bruciando.', 'Sono di cera.', 'Sto sulla torta di compleanno.']},
  ],
};

const _lingue = ['en', 'es', 'pt', 'fr', 'de'];

/// Parole vicine che un giocatore direbbe: per «spiaggia» (prima parola) e per «chiave» (Daily del 7/12).
const _vicine = {
  'en': ('sand', 'lock'),
  'es': ('arena', 'cerradura'),
  'pt': ('areia', 'fechadura'),
  'fr': ('sable', 'serrure'),
  'de': ('sand', 'schloss'),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final (famiglia, file) in [('AffinitySans', 'DMSans'), ('AffinitySerif', 'CormorantGaramond')]) {
      final font = FontLoader(famiglia)..addFont(rootBundle.load('assets/caratteri/$file.ttf'));
      await font.load();
    }
  });

  for (final l in _lingue) {
    testWidgets('$l: prima apertura, intro e Daily giocati con il motore $l (mai italiano)', (tester) async {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final dir = Directory.systemTemp.createTempSync('lingue-$l');
      addTearDown(() => dir.deleteSync(recursive: true));
      PathProviderPlatform.instance = _Percorsi(dir.path);
      SharedPreferences.setMockInitialValues({'allusive-lingua': l, 'avvio_logo_visto': true});
      Gioco.statoMotore.value = null;

      // server finto: motore della lingua scaricabile, Daily e enigmi di Surrexi solo italiani
      final scaricati = <String>[];
      final server = MockClient((req) async {
        final p = req.url.path;
        if (p.startsWith('/api/motore/')) {
          final f = File('../../data/motore/${p.substring('/api/motore/'.length)}');
          scaricati.add(p);
          if (!f.existsSync()) return http.Response('no', 404);
          return http.Response.bytes(await f.readAsBytes(), 200);
        }
        if (p == '/api/daily') return http.Response(jsonEncode(_dailySoloItaliano), 200);
        if (p == '/api/enigmi') return http.Response(jsonEncode(_approvati), 200);
        return http.Response('{}', 404);
      });

      late Gioco g;
      await tester.runAsync(() => http.runWithClient(() async {
            await Lingua.carica();
            g = await Gioco.carica();
          }, () => server));
      expect(Lingua.codice.value, l);

      // 1) finché il motore non è pronto l'app è coperta: niente schermate di gioco con il motore italiano
      await tester.pumpWidget(AffinityApp(gioco: Future.value(g)));
      await tester.pump();
      if (Gioco.statoMotore.value != null) {
        expect(find.byKey(const ValueKey('porta-motore')), findsOneWidget);
        expect(find.textContaining(Lingua.nomi[l]!), findsWidgets);
        await _foto(tester, '${l}_0_preparo');
      }
      await tester.runAsync(() async {
        for (var i = 0; i < 600 && (g.linguaMotore != l || Gioco.statoMotore.value != null); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      });
      expect(Gioco.statoMotore.value, isNull, reason: 'motore $l non pronto');
      expect(g.linguaMotore, l);
      expect(g.sasd.percentuali, isNull, reason: 'non è il motore italiano');
      expect(g.sasd, isNot(same(g.sasdItaliano)));
      expect(scaricati, containsAll(['/api/motore/$l/vocabolario.txt', '/api/motore/$l/vettori.bin']));
      expect(File('${dir.path}/gioco/motore-v1/$l/vettori.bin').existsSync(), isTrue, reason: 'resta sul telefono');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('porta-motore')), findsNothing);

      // 2) intro: «La prima parola» nella lingua del giocatore, giocata con la tastiera del gioco
      final ospite = find.text(tr('Entra come ospite'));
      await tester.ensureVisible(ospite);
      await tester.tap(ospite);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final intro = primoEnigma.inLingua(l);
      expect(intro.lingua, l);
      final italiana = intro.parolaItaliana, soluzione = intro.parola;
      expect(find.text(intro.indizi[intro.indizi.length - 2]), findsOneWidget, reason: 'indizio nella lingua $l');
      _controllaTastiera(l);
      if (!g.sasd.conosce(italiana)) {
        await _scrivi(tester, italiana);
        expect(find.text(tr('Questa parola manca dal dizionario. Provane un’altra.')), findsOneWidget,
            reason: '«$italiana» è italiana: in $l non vale');
      }
      expect(italiana, 'spiaggia');
      final vicina = _vicine[l]!.$1;
      await _scrivi(tester, vicina);
      final pVicina = g.sasd.valuta(intro, vicina).percentuale!;
      expect(pVicina, greaterThan(0), reason: '«$vicina» è una parola $l');
      expect(find.textContaining(vicina), findsWidgets);
      await _foto(tester, '${l}_1_intro_tentativo');
      await _scrivi(tester, soluzione);
      expect(find.text(tr('Bravissimo! «{parola}» trovata in {n} tentativi. Ogni giorno c’è una parola nuova da scoprire.',
          {'parola': soluzione, 'n': 2})), findsOneWidget);
      await _foto(tester, '${l}_2_intro_risolta');

      // 3) Daily: il server dà «matita» solo in italiano → si gioca il Daily del catalogo, tradotto
      late Enigma daily;
      await tester.runAsync(() => http.runWithClient(() async => daily = await g.dailyDiOggi(), () => server));
      expect(daily.id, isNot('aehtra-247'), reason: 'il Daily solo italiano non esce in $l');
      expect(daily.lingua, l);
      expect(daily.inTutteLeLingue, isTrue);
      expect(g.sasd.conosce(daily.parola) || daily.parola.contains(' '), isTrue, reason: 'soluzione «${daily.parola}» nel motore $l');

      // 4) enigmi di Surrexi solo italiani: non entrano nel gioco in $l
      await tester.runAsync(() => http.runWithClient(() => g.scaricaEnigmiAehtra(), () => server));
      expect(g.catalogo.tuttiAehtra.map((e) => e.id), contains('aehtra-900'));
      expect(g.catalogo.aehtra, isEmpty);
      expect(g.catalogo.tutti.where((e) => e.lingua != l), isEmpty, reason: 'nessun enigma in italiano in $l');
      expect(g.catalogo.tutti.length, greaterThan(300));

      // la partita si gioca sul Daily del 7/12 (chiave), tradotto: parola vicina, poi la soluzione
      final ponte = _vicine[l]!.$2;
      final chiave = g.catalogo.tutti.firstWhere((e) => e.parolaItaliana == 'chiave');
      expect(chiave.lingua, l);
      await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: PortaMotore(
          child: SchermataPartita(gioco: g, enigma: chiave, modo: Modo.daily, titolo: 'DAILY'))));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(chiave.indizi.first), findsWidgets, reason: 'primo indizio nella lingua $l');
      // una parola italiana lontana non è una parola della lingua: non dà percentuali
      // («chiave» no: in portoghese è un errore di battitura di «chave», la soluzione)
      expect(g.sasd.conosce('chiavistello'), isFalse);
      expect(g.sasd.riconosci(chiave, 'chiavistello').parola, isNull);
      await _scrivi(tester, 'chiavistello', invia: tr('Invia'));
      expect(find.textContaining('chiavistello'), findsWidgets);
      expect(find.textContaining('chiavistello ·'), findsNothing, reason: 'nessuna percentuale per una parola italiana');
      await _scrivi(tester, ponte, invia: tr('Invia'));
      final pPonte = g.sasd.valuta(chiave, ponte).percentuale!;
      expect(pPonte, greaterThan(0), reason: '«$ponte» è una parola $l');
      expect(find.textContaining(formattaPct(pPonte)), findsWidgets);
      await _foto(tester, '${l}_3_daily_caldo');
      await _scrivi(tester, chiave.parola, invia: tr('Invia'));
      await tester.pump(const Duration(seconds: 2));
      await _foto(tester, '${l}_4_daily_risolto');
      // ignore: avoid_print
      print('PROVA $l: intro «$soluzione» ($vicina ${formattaPct(pVicina)}), Daily «${chiave.parola}» '
          '(${ponte} ${formattaPct(pPonte)}), motore ${g.sasd.parole} parole, enigmi ${g.catalogo.tutti.length}');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 2));
    });
  }

  testWidgets('senza rete il motore non si scarica: resta la copertura con Riprova (mai italiano)', (tester) async {
    final dir = Directory.systemTemp.createTempSync('lingue-rete');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dir.path);
    SharedPreferences.setMockInitialValues({'allusive-lingua': 'de', 'avvio_logo_visto': true});
    Gioco.statoMotore.value = null;
    final giu = MockClient((req) async => http.Response('', 503));
    late Gioco g;
    await tester.runAsync(() => http.runWithClient(() async {
          await Lingua.carica();
          g = await Gioco.carica();
          for (var i = 0; i < 100 && Gioco.statoMotore.value?.errore != true; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
        }, () => giu));
    expect(Gioco.statoMotore.value, (lingua: 'de', errore: true));
    await tester.pumpWidget(AffinityApp(gioco: Future.value(g)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('porta-motore')), findsOneWidget);
    expect(find.text(tr('Riprova')), findsOneWidget);
    expect(find.byType(Tastiera), findsNothing, reason: 'nessuna partita con il motore italiano');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
  });

  test('motore: soluzione senza accenti, commenti e aiuti tradotti', () {
    expect(senzaAccenti('straße'), 'strasse');
    expect(senzaAccenti('árbol'), 'arbol');
    final voc = ['árbol', 'casa', 'perro', ...List.generate(1200, (i) => 'p$i')].join('\n');
    final vet = Uint8List(1203 * 8);
    for (var i = 0; i < vet.length; i++) {
      vet[i] = (i * 37 + 11) % 251;
    }
    final s = Sasd.daDati(vocabolario: voc, vettori: vet);
    final e = const Enigma(id: 'x', parola: 'árbol', indizi: ['a', 'b', 'c'], lingua: 'es');
    expect(s.valuta(e, 'arbol').esatta, isTrue);
    expect(s.valuta(e, 'árbol').esatta, isTrue);
    final prima = traduciMotore;
    traduciMotore = (t, v) => 'EN:${riempiSegnaposto(t, v)}';
    addTearDown(() => traduciMotore = prima);
    expect(Partita(e, s).indiziExtra.first, 'EN:La parola ha 5 lettere.');
    expect(Regista().indizio(2).frase, startsWith('EN:'));
  });
}

/// Le parole lunghe degli indizi (come le leggerebbe un giocatore).
List<String> _paroleDi(Iterable<String> indizi) => [
      for (final i in indizi)
        for (final w in normalizza(i.replaceAll(RegExp(r"[^\p{L}]+", unicode: true), ' ')).split(' '))
          if (w.length >= 5) w
    ];

void _controllaTastiera(String l) {
  final accenti = Tastiera.accentiPerLingua[l]!;
  final varianti = Tastiera.varianti(l);
  final tasti = find.descendant(of: find.byType(Tastiera), matching: find.byType(Text));
  final scritte = {for (final e in tasti.evaluate()) (e.widget as Text).data};
  // come sull'iPhone: gli accenti si raggiungono tenendo premuta la lettera base, l'apostrofo ha il suo tasto
  for (final a in accenti) {
    if (a == "'") {
      expect(scritte, contains(a), reason: 'tasto apostrofo in $l');
    } else {
      final base = senzaAccenti(a)[0];
      expect(scritte, contains(base), reason: 'tasto «$base» per «$a» in $l');
      expect(varianti[base], contains(a), reason: '«$a» tenendo premuto «$base» in $l');
    }
  }
  for (final it in ['ì', 'ò'].where((x) => !accenti.contains(x))) {
    expect(varianti.values.expand((v) => v), isNot(contains(it)), reason: 'nessun accento italiano «$it» in $l');
  }
  expect(scritte, contains(tr('spazio')));
  if (l != 'it') expect(scritte, isNot(contains('spazio')), reason: '«spazio» tradotto in $l');
}

/// Scrive [parola] toccando i tasti della tastiera del gioco e la invia. Le lettere accentate si
/// scrivono come sull'iPhone: si tiene premuta la lettera base, si scorre sulla variante e si lascia.
Future<void> _scrivi(WidgetTester tester, String parola, {String? invia}) async {
  final tastiera = find.byType(Tastiera);
  final varianti = Tastiera.varianti(Lingua.codice.value);
  for (final c in parola.split('')) {
    final base = c == ' ' || c == "'" ? c : senzaAccenti(c)[0];
    final tasto = find.descendant(of: tastiera, matching: find.text(c == ' ' ? tr('spazio') : base));
    expect(tasto, findsWidgets, reason: 'manca il tasto «$base» per scrivere «$parola»');
    if (base == c) {
      await tester.tap(tasto.first, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 30));
      continue;
    }
    final i = varianti[base]?.indexOf(c) ?? -1;
    expect(i, greaterThanOrEqualTo(0), reason: '«$c» non si raggiunge da «$base»');
    final gesto = await tester.startGesture(tester.getCenter(tasto.first));
    await tester.pump(const Duration(milliseconds: 450));
    final voce = find.text(c).last; // la bolla delle varianti sopra il tasto
    await gesto.moveTo(tester.getCenter(voce));
    await tester.pump();
    await gesto.up();
    await tester.pump(const Duration(milliseconds: 30));
  }
  await tester.tap(find.descendant(of: tastiera, matching: find.text(invia ?? tr('Invia'))).first, warnIfMissed: false);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _foto(WidgetTester tester, String nome) async {
  if (!autoUpdateGoldenFiles) return; // le foto solo con --update-goldens (prove per Andrei, non confronti)
  final ctx = tester.element(find.byType(MaterialApp).first);
  await tester.runAsync(() => precacheImage(const AssetImage(kImgSfondo), ctx));
  await tester.pump(const Duration(milliseconds: 100));
  await expectLater(find.byType(MaterialApp).first, matchesGoldenFile('prove_lingue/$nome.png'));
}
