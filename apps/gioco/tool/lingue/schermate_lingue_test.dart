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
void main() {
  final lingua = Platform.environment['AFFINITY_LINGUA'] ?? 'en';
  final compatta = Platform.environment['AFFINITY_SCHERMO'] == 'compatto';
  final rapporto = <String>[];
  setUpAll(() async {
    if (lingua != 'it') {
      final m = jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync()) as Map<String, dynamic>;
      Lingua.perProve(lingua, {for (final e in m.entries) if (!e.key.startsWith('@') && e.value is String && (e.value as String).isNotEmpty) e.key: e.value as String});
    }
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Italic.ttf', 'Roboto-Light.ttf', 'Roboto-Black.ttf'].map((f) => '$d/$f').followedBy(['/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']).toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
    await _font('Georgia', ['/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf']);
  });


  tearDownAll(() {
    final f = File('tool/lingue/foto/$lingua${compatta ? '-320' : ''}/rapporto.txt')..createSync(recursive: true);
    f.writeAsStringSync(rapporto.isEmpty ? 'Nessun testo fuori dai bordi.\n' : rapporto.join('\n'));
  });

  final viste = <String, Widget Function(Gioco)>{
    'SchermataAltreModalita': (g) => SchermataAltreModalita(gioco: g),
    'SchermataAmici': (g) => SchermataAmici(gioco: g),
    'SchermataAvventura': (g) => SchermataAvventura(gioco: g),
    'SchermataCostellazioni': (g) => SchermataCostellazioni(gioco: g),
    'SchermataSvela': (g) => SchermataSvela(gioco: g),
    'SchermataBacheca': (g) => SchermataBacheca(gioco: g),
    'SchermataBenvenuto': (g) => SchermataBenvenuto(gioco: g),
    'SchermataCategorie': (g) => SchermataCategorie(gioco: g),
    'SchermataClub': (g) => SchermataClub(gioco: g, prova: const {
          'club': {
            'atlante': {'corrente':{'nome':'Lira','settimana':'2026-49','obiettivo':5,'giorni':{'2026-12-01':['giulia.b','andrei'],'2026-12-02':['marco_92']}},'archivio':[]},
            'nome': 'Le Sinapsi', 'sigla': 'SIN', 'stemma': {'f': 0, 's': 6, 'c1': 1, 'c2': 0}, 'motto': 'Una parola tira l\'altra',
            'annuncio': 'Stasera guerra contro Via Lattea: tutti dentro!', 'aperto': true, 'req': {'livello': 5, 'duelli': 0},
            'livello': 4, 'xp': 41, 'xpProssimo': 64, 'lega': 1, 'cassa': 420, 'boostFino': 0, 'ruolo': 'capo', 'posizione': 3,
            'punti': 1530, 'obiettivo': 2400, 'obiettivoFatto': false, 'serie': 4,
            'membri': [
              {'nick': 'giulia.b', 'punti': 640, 'sempre': 5200, 'parole': 18, 'ruolo': 'vice', 'grado': 'veterano', 'inattivo': false, 'io': false, 'ritratto': '', 'cornice': '', 'livello': 14},
              {'nick': 'andrei', 'punti': 520, 'sempre': 6100, 'parole': 15, 'ruolo': 'capo', 'grado': 'veterano', 'inattivo': false, 'io': true, 'ritratto': '', 'cornice': '', 'livello': 12},
              {'nick': 'marco_92', 'punti': 370, 'sempre': 900, 'parole': 9, 'ruolo': 'membro', 'grado': 'recluta', 'inattivo': false, 'io': false, 'ritratto': '', 'cornice': '', 'livello': 6},
            ],
            'missioni': [
              {'id': 'parole', 'testo': 'Trovate 32 parole oggi', 'obiettivo': 32, 'valore': 32, 'fatta': true},
              {'id': 'gioc', 'testo': '5 membri diversi giocano oggi', 'obiettivo': 5, 'valore': 3, 'fatta': false},
              {'id': 'partite', 'testo': 'Giocate 64 partite oggi', 'obiettivo': 64, 'valore': 40, 'fatta': false},
            ],
            'giorni': {}, 'stelle': [{'p': 'luna', 'n': 'andrei'}, {'p': 'mare', 'n': 'giulia.b'}, {'p': 'vento', 'n': 'marco_92'}],
            'diario': [{'t': '2026-12-01T09:00:00Z', 'testo': 'Missione compiuta: trovate 32 parole oggi'}],
            'onori': [{'titolo': 'Miglior risolutore', 'nick': 'giulia.b'}], 'trofei': ['100 parole trovate', '1 obiettivi raggiunti'],
            'richieste': [], 'indovinelli': [], 'donazioni': [],
            'rivale': {'nome': 'Via Lattea', 'punti': 1710, 'sigla': 'VLT'},
            'guerra': {'id': 'x', 'cerca': false, 'avversario': 'Via Lattea', 'noi': 340, 'loro': 280, 'enigmi': ['a', 'b', 'c'], 'fatti': [85, 0, 0], 'fine': 1893456000000, 'chiusa': false, 'vince': ''},
            'stanza': null, 'enigma': {'id': 'x', 'giorno': '2026-12-03', 'autori': ['giulia.b'], 'risolti': 1, 'servono': 2, 'fatto': false, 'bonus': false}, 'evento': null,
            'torneo': {'attivo': false, 'classifica': []}, 'fusione': null,
            'aethra': {'motto': 'Ogni parola trovata accende una stella in più.', 'commento': ''}, 'gettoni': 74, 'acquisti': ['titolo_club'],
          },
          'classifica': [
            {'nome': 'Stelle Cadenti', 'sigla': 'STC', 'membri': 30, 'punti': 2410, 'livello': 7, 'lega': 2, 'aperto': false},
            {'nome': 'Le Sinapsi', 'sigla': 'SIN', 'membri': 3, 'punti': 1530, 'livello': 4, 'lega': 1, 'aperto': true},
          ],
        }),
    'SchermataCompetizioni': (g) => SchermataCompetizioni(gioco: g),
    'CostellazionePersonale': (g) => CostellazionePersonale(gioco: g),
    'SchermataDetective': (g) => SchermataDetective(gioco: g),
    'SchermataDiario': (g) => SchermataDiario(gioco: g),
    'SchermataFilo': (g) => SchermataFilo(gioco: g),
    'SchermataHome': (g) => SchermataHome(gioco: g),
    'SchermataImpostazioni': (g) => SchermataImpostazioni(gioco: g),
    'SchermataInfinito': (g) => SchermataInfinito(gioco: g),
    'SchermataIntro': (g) => SchermataIntro(gioco: g, dopo: const SizedBox()),
    'SchermataLega': (g) => SchermataLega(gioco: g),
    'SchermataMappa': (g) => SchermataMappa(gioco: g),
    'SchermataCatena': (g) => SchermataCatena(gioco: g),
    'SchermataIntruso': (g) => SchermataIntruso(gioco: g),
    'SchermataPonte': (g) => SchermataPonte(gioco: g),
    'SchermataOrdina': (g) => SchermataOrdina(gioco: g),
    'SchermataMinigiochi': (g) => SchermataMinigiochi(gioco: g),
    'SchermataContrario': (g) => SchermataContrario(gioco: g),
    'SchermataDuello': (g) => SchermataDuello(gioco: g),
    'SchermataCreaEnigma': (g) => SchermataCreaEnigma(gioco: g),
    'SchermataMieProposte': (g) => SchermataMieProposte(gioco: g),
    'SchermataParole': (g) => SchermataParole(gioco: g),
    'SchermataStorico': (g) => SchermataStorico(gioco: g),
    'SchermataModalita': (g) => SchermataModalita(gioco: g),
    'SchermataNegozio': (g) => SchermataNegozio(gioco: g),
    'SchermataClassifica': (g) => SchermataClassifica(gioco: g),
    'SchermataTorneo': (g) => SchermataTorneo(gioco: g),
    'SchermataParlaAethra': (g) => SchermataParlaAethra(gioco: g),
    'SchermataParty': (g) => SchermataParty(gioco: g),
    'SchermataPartyHub': (g) => SchermataPartyHub(gioco: g),
    'SchermataPosta': (g) => SchermataPosta(gioco: g),
    'SchermataProfilo': (g) => SchermataProfilo(gioco: g),
    'SchermataProva': (g) => SchermataProva(gioco: g),
    'SchermataRuota': (g) => SchermataRuota(gioco: g),
    'SchermataProfiloPubblico': (g) => SchermataProfiloPubblico(gioco: g, nick: 'nova'),
    'SchermataAttivita': (g) => SchermataAttivita(gioco: g),
    'SchermataStagione': (g) => SchermataStagione(gioco: g),
    'SchermataArchivio': (g) => SchermataArchivio(gioco: g),
    'SchermataStanze': (g) => SchermataStanze(gioco: g),
    'SchermataTorneoOnline': (g) => SchermataTorneoOnline(gioco: g, id: 'anteprima'),
    'SchermataTutorial': (g) => SchermataTutorial(gioco: g),
    'SchermataPartita': (g) => SchermataPartita(gioco:g, enigma:g.catalogo.base.first, modo:Modo.classic),
  };
  for (final voce in viste.entries) {
    testWidgets(voce.key, (tester) async {
      tester.view.physicalSize = compatta ? const Size(320, 690) : const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dati = Directory.systemTemp.createTempSync('affinity-lingua');
      addTearDown(() => dati.deleteSync(recursive: true));
      PathProviderPlatform.instance = _Percorsi(dati.path);
      SharedPreferences.setMockInitialValues({'affinity-percorso-ospite-solo': 10, 'affinity-percorso-ospite-vittorie': 10});
      late Gioco g;
      await tester.runAsync(() async { g = await Gioco.carica(); });
      if (lingua != 'it') Lingua.codice.value = lingua;
      final originale = FlutterError.onError;
      final errori = <String>[];
      FlutterError.onError = (d) {
        final t = d.exceptionAsString();
        if (t.contains('overflowed')) {
          final dove = d.informationCollector?.call().map((e) => e.toString()).where((s) => s.contains('file:///') || s.contains('creator')).take(2).join(' ') ?? '';
          errori.add('${t.split('\n').first} $dove');
        } else {
          errori.add('ERRORE: ${t.split('\n').first}');
        }
      };
      try {
        await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: temaAffinity, home: voce.value(g)));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 350)));
        await tester.pump(const Duration(seconds: 1));
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('foto/$lingua${compatta ? '-320' : ''}/${voce.key}.png'));
      } finally {
        FlutterError.onError = originale;
      }
      for (final e in errori.toSet()) {
        rapporto.add('${voce.key}: $e');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
