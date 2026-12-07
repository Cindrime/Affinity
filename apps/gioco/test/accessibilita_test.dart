// Prova fissa di accessibilità (nono giro, dicembre 2026): nelle schermate principali ogni tasto è
// alto e largo almeno 44 punti (misura minima Apple) e ha un nome che VoiceOver può leggere.
// Le schermate con la tastiera del gioco non ci sono: le lettere sono larghe come quelle dell'iPhone.
import 'dart:io';

import 'package:affinity/schermate/altre_modalita.dart';
import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/schermate/online.dart';
import 'package:affinity/schermate/amici.dart';
import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/categorie.dart';
import 'package:affinity/schermate/competizioni_hub.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/schermate/lega.dart';
import 'package:affinity/schermate/mappa.dart';
import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/modalita_hub.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/party.dart';
import 'package:affinity/schermate/party_hub.dart';
import 'package:affinity/schermate/posta.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/schermate/stagione.dart';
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

void main() {
  setUpAll(() async {
    for (final (famiglia, file) in [('AffinitySans', 'DMSans'), ('AffinitySerif', 'CormorantGaramond')]) {
      await (FontLoader(famiglia)..addFont(rootBundle.load('assets/caratteri/$file.ttf'))).load();
    }
  });
  final schermate = <String, Widget Function(Gioco)>{
    'Home': (g) => SchermataHome(gioco: g),
    'Modalità': (g) => SchermataModalita(gioco: g),
    'Altre modalità': (g) => SchermataAltreModalita(gioco: g),
    'Impostazioni': (g) => SchermataImpostazioni(gioco: g),
    'Profilo': (g) => SchermataProfilo(gioco: g),
    'Negozio': (g) => SchermataNegozio(gioco: g),
    'Vetrina': (g) => SchermataBacheca(gioco: g),
    'Party': (g) => SchermataParty(gioco: g),
    'Party hub': (g) => SchermataPartyHub(gioco: g),
    'Storico': (g) => SchermataStorico(gioco: g),
    'Categorie': (g) => SchermataCategorie(gioco: g),
    'Stagione': (g) => SchermataStagione(gioco: g),
    'Posta': (g) => SchermataPosta(gioco: g),
    'Mappa': (g) => SchermataMappa(gioco: g),
    'Ruota': (g) => SchermataRuota(gioco: g),
    'Lega': (g) => SchermataLega(gioco: g),
    'Competizioni': (g) => SchermataCompetizioni(gioco: g),
    'Amici': (g) => SchermataAmici(gioco: g),
    'Detective': (g) => SchermataDetective(gioco: g),
    'Avventura': (g) => SchermataAvventura(gioco: g),
    'Club': (g) => SchermataClub(gioco: g, prova: const {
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
    'Torneo online': (g) => SchermataTorneoOnline(gioco: g, id: 'anteprima'),
    'Tornei': (g) => SchermataTorneo(gioco: g),
    'Classifica': (g) => SchermataClassifica(gioco: g),
  };
  for (final voce in schermate.entries) {
    testWidgets('${voce.key}: tasti da 44 punti con un nome', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dati = Directory.systemTemp.createTempSync('accessibilita');
      addTearDown(() => dati.deleteSync(recursive: true));
      PathProviderPlatform.instance = _Percorsi(dati.path);
      SharedPreferences.setMockInitialValues({'affinity-percorso-ospite-solo': 10, 'affinity-percorso-ospite-vittorie': 10});
      final g = (await tester.runAsync(Gioco.carica))!;
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: voce.value(g)));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(seconds: 1));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantica.dispose();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
