import 'atlante_viste.dart';
import 'dart:convert';

import 'package:affinity/schermate/amici.dart';
import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/schermate/competizioni_hub.dart';
import 'package:affinity/schermate/lega.dart';
import 'package:affinity/schermate/online.dart';
import 'package:affinity/schermate/parla_aethra.dart';
import 'package:affinity/schermate/party.dart';
import 'package:affinity/schermate/party_hub.dart';
import 'package:affinity/schermate/posta.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/schermate/rivali.dart';
import 'package:affinity/schermate/round_stanza.dart';
import 'package:affinity/schermate/sociale.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/schermate/torneo_serale.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/disponibilita_aethra.dart';
import 'package:affinity/servizi/posta.dart';
import 'package:affinity/servizi/premi.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'classica_indizi_test.dart' show preparaGioco;
import 'ripasso_tornei_online_a_test.dart' show torneoDiProva;
import 'varianti_stanza_test.dart' show stato;

Future<http.Response> _risposta(http.Request req) async {
  final via = req.url.pathSegments.last;
  if (via == 'torneo-stato') return torneoDiProva();
  final dati = switch (via) {
    'surrexi-giocatori' => {'chat': 'monete'},
    'aethra-stato' => {'puoParlare': true, 'crediti': 12},
    'attivita-amici' => {
        'attivita': [
          {
            'nick': 'vega',
            'testo': 'ha vinto un duello',
            't': '2026-10-01T10:00:00Z',
          },
        ],
      },
    'rivali-circuito' => {
        'rivali': [
          {
            'id': 'nora',
            'nick': 'nora',
            'nome': 'Nora',
            'punti': 6,
            'partite': 2,
            'vinte': 2,
          },
        ],
      },
    'tornei' => {
        'capienze': [4, 8],
        'tornei': [],
      },
    'serale' => {'attivo': false, 'enigmi': []},
    _ => <String, dynamic>{},
  };
  return http.Response.bytes(
    utf8.encode(jsonEncode(dati)),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Map<String, dynamic> _torneo(Gioco g) => {
      'attivo': true,
      'restano': 12,
      'premi': [80, 50, 30],
      'enigmi': g.catalogo.liberi.take(5).map((e) => e.id).toList(),
      'mio': {
        'fatti': [0],
        'punti': 20,
      },
    };

Widget _pannello(Widget contenuto) => Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: contenuto,
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(caricaFontViste);

  final viste = <(String, Widget Function(Gioco), Finder Function())>[
    (
      'Amici',
      (g) => SchermataAmici(
            gioco: g,
            amiciProva: const {
              'codice': 'AFF-TEST',
              'amici': [
                {'nick': 'vega', 'livello': 2, 'elo': 1000},
              ],
            },
          ),
      () => find.text('Il tuo codice amico'),
    ),
    ('Bacheca', (g) => SchermataBacheca(gioco: g), () => find.text('Bacheca')),
    (
      'Club',
      (g) => SchermataClub(gioco: g, prova: const {}),
      () => find.text('Fonda il tuo club'),
    ),
    (
      'Competizioni',
      (g) => SchermataCompetizioni(gioco: g),
      () => find.text('Competizioni'),
    ),
    (
      'Lega',
      (g) => SchermataLega(
            gioco: g,
            prova: const {
              'lega': 1,
              'divisione': 'Bronzo',
              'posizione': 2,
              'premi': [80, 50, 30],
              'membri': [
                {'nick': 'vega', 'punti': 54},
                {'nick': 'luna', 'io': true, 'punti': 24},
              ],
            },
          ),
      () => find.text('Divisione Bronzo'),
    ),
    (
      'Classifica',
      (g) => SchermataClassifica(
            gioco: g,
            prova: const {
              'classifica': [
                {'nick': 'vega', 'pos': 1, 'valore': 1130, 'sigla': ''},
                {
                  'nick': 'luna',
                  'pos': 2,
                  'valore': 1091,
                  'io': true,
                  'sigla': ''
                },
              ],
              'totale': 2,
              'mia': {'pos': 2, 'valore': 1091},
            },
          ),
      () => find.text('1091 punti'),
    ),
    (
      'Tornei',
      (g) => SchermataTorneo(gioco: g, prova: _torneo(g)),
      () => find.text('Arena dei tornei'),
    ),
    (
      'Chat Surrexi',
      (g) {
        serviziSurrexi.value = const ServiziSurrexi(chat: 'monete');
        return SchermataParlaAethra(gioco: g);
      },
      () => find.byType(TextField),
    ),
    (
      'Party',
      (g) => SchermataParty(gioco: g),
      () => find.text('Da 2 a 6 giocatori su un solo telefono'),
    ),
    (
      'Party Mode',
      (g) => SchermataPartyHub(gioco: g),
      () => find.text('Party Mode'),
    ),
    (
      'Posta',
      (g) => SchermataPosta(gioco: g),
      () => find.text('Invito di Vega'),
    ),
    ('Profilo', (g) => SchermataProfilo(gioco: g), () => find.text('@luna')),
    (
      'Rivali',
      (g) => Scaffold(
            body: SafeArea(child: RivaliClassica(gioco: g)),
          ),
      () => find.text('@nora'),
    ),
    for (final variante in ['intesa', 'bluff'])
      (
        'Round $variante',
        (g) => Scaffold(
              body: SafeArea(
                child: RoundStanza(
                  gioco: g,
                  stanza: stato(variante),
                  enigma: g.catalogo.liberi.first,
                  invia: (_) async => true,
                ),
              ),
            ),
        () => find.textContaining(
              variante == 'intesa' ? 'Intesa  ·' : 'Bluff  ·',
            ),
      ),
    (
      'Profilo pubblico',
      (g) => SchermataProfiloPubblico(
            gioco: g,
            nick: 'vega',
            prova: const {
              'nick': 'vega',
              'livello': 9,
              'elo': 930,
              'settimana': 21,
              'mese': 140,
              'duello': 984,
              'gradoIndice': 2,
              'ritratto': 'avatar_pilota',
              'partite': 40,
              'vittorie': 18,
              'serie': 4,
              'amico': true,
              'io': false,
              'ultimo': '',
              'da': '',
            },
          ),
      () => find.text('Elo duelli'),
    ),
    (
      'Attività',
      (g) => SchermataAttivita(gioco: g),
      () => find.textContaining('ha vinto un duello', findRichText: true),
    ),
    (
      'Stanze',
      (g) => SchermataStanze(gioco: g),
      () => find.text('Entra con codice'),
    ),
    (
      'Tornei online',
      (g) => _pannello(TorneiOnline(gioco: g)),
      () => find.text('Crea il tuo torneo'),
    ),
    (
      'Torneo online in corso',
      (g) => SchermataTorneoOnline(gioco: g, id: 'test'),
      () => find.text('Regole'),
    ),
    (
      'Torneo serale',
      (g) => _pannello(TorneoSerale(gioco: g, prova: _torneo(g))),
      () => find.textContaining('Restano 12 minuti'),
    ),
    (
      'Pagella',
      (g) => _pannello(
            PagellaParty(
              imp: ImpostazioniParty()
                ..giocatori = [
                  GiocatoreParty('Vega', 'avatar_pilota')..segna('sole', 79),
                  GiocatoreParty('Luna', 'avatar')..trovate = 2,
                ],
            ),
          ),
      () => find.textContaining('Vega ·'),
    ),
    (
      'Invito',
      (g) => _pannello(const CodiceInvito('12345')),
      () => find.text('12345'),
    ),
    (
      'Barra stanza',
      (g) => _pannello(BarraStanza(stanza: stato('intesa'), round: 0)),
      () => find.text('luna'),
    ),
    (
      'Reazione',
      (g) => _pannello(
            const ReazioneRicevuta(
              {
                'avversario': 'vega',
                'esito': 'vinta',
                'reazione': {'mia': false, 'id': 'bene'},
              },
              {'bene': 'Ben fatto!'},
            ),
          ),
      () => find.textContaining('Ben fatto!'),
    ),
    (
      'Premio',
      (g) => _pannello(
            ImmaginePremio(x: premiBacheca.first, vinto: true, dimensione: 80),
          ),
      () => find.byType(Image),
    ),
    (
      'Fascia torneo',
      (g) => _pannello(
            const DettaglioFascia({
              'inizio': '2026-10-10T21:00:00Z',
              'tabelloni': [
                {'posti': 4},
              ],
            }),
          ),
      () => find.textContaining('4 iscritti'),
    ),
  ];

  for (final misura in const [Size(320, 568), Size(430, 932)]) {
    testWidgets(
      'Social · ${misura.width.toInt()}×${misura.height.toInt()}',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = misura;
        t.view.padding = const FakeViewPadding(top: 24, bottom: 16);
        addTearDown(t.view.reset);
        final servizi = serviziSurrexi.value;
        final percorsi = PathProviderPlatform.instance;
        final motore = Gioco.statoMotore.value;
        final riprova = Gioco.riprovaMotore;
        addTearDown(() {
          serviziSurrexi.value = servizi;
          PathProviderPlatform.instance = percorsi;
          Gioco.statoMotore.value = motore;
          Gioco.riprovaMotore = riprova;
        });
        final server = MockClient(_risposta);
        addTearDown(server.close);
        await http.runWithClient(() async {
          final g = await preparaGioco(t, server: server);
          g.account
            ..token = 'sessione'
            ..nick = 'luna'
            ..codice = 'AFF-TEST';

          // Un solo catalogo per misura. Ogni vista ha un Navigator nuovo.
          for (final (nome, costruisci, riscontro) in viste) {
            debugPrint('Social $misura · $nome');
            final prima = serviziSurrexi.value;
            final preferenze = {
              for (final chiave in ['affinity-posta', 'surrexi-servizi'])
                chiave: g.prefs.getString(chiave),
            };
            try {
              if (nome == 'Posta') {
                await Posta.aggiungi(
                  g.prefs,
                  Lettera(
                    id: 'test',
                    tipo: 'sfida',
                    titolo: 'Invito di Vega',
                    testo: 'Gioca un duello.',
                  ),
                );
              }
              final vista = costruisci(g);
              await t.pumpWidget(MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: temaAffinity,
                locale: Lingua.locale,
                supportedLocales: Lingua.locali,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: vista,
              ));
              await t.pump();
              await t.pump(const Duration(milliseconds: 600));
              await t.pump();
              expect(t.takeException(), isNull, reason: nome);
              expect(find.byWidget(vista), findsOneWidget, reason: nome);
              expect(riscontro(), findsWidgets, reason: nome);
              await osservaVista(t, 'social', nome);
            } finally {
              // Le viste con aggiornamenti periodici vanno smontate prima di avanzare il tempo.
              await t.pumpWidget(const SizedBox.shrink());
              await t.pump(const Duration(minutes: 2));
              serviziSurrexi.value = prima;
              for (final voce in preferenze.entries) {
                final valore = voce.value;
                if (g.prefs.getString(voce.key) == valore) continue;
                if (valore == null) {
                  await g.prefs.remove(voce.key);
                } else {
                  await g.prefs.setString(voce.key, valore);
                }
              }
              expect(t.takeException(), isNull, reason: 'Chiusura $nome');
            }
          }
        }, () => server);
      },
    );
  }
}
