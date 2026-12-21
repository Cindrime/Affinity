import 'atlante_viste.dart';
import 'dart:convert';

import 'package:affinity/schermate/admin.dart';
import 'package:affinity/schermate/admin_aspetto.dart';
import 'package:affinity/schermate/admin_contenuti.dart';
import 'package:affinity/schermate/admin_copertine.dart';
import 'package:affinity/schermate/admin_diagnostica.dart';
import 'package:affinity/schermate/admin_eta.dart';
import 'package:affinity/schermate/admin_studio.dart';
import 'package:affinity/schermate/revisione_cieca.dart';
import 'package:affinity/schermate/studio_vfx.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'classica_indizi_test.dart' show preparaGioco;

const _indizi = [
  'Si incontra sulla costa.',
  'È visibile da lontano.',
  'Resta acceso di notte.',
  'Ha una lampada in cima.',
  'La sua luce guida le navi.',
];
const _enigma = <String, dynamic>{
  'id': 'aehtra-42',
  'parola': 'faro',
  'stato': 'nuovo',
  'creato': '2026-10-15T09:00:00Z',
  'indizi': _indizi,
  'lingue': {
    'it': {
      'accettate': ['faro'],
      'indizi': _indizi,
    },
    'en': {
      'accettate': ['lighthouse'],
      'indizi': [
        'It stands by the sea.',
        'It is visible from afar.',
        'It shines at night.',
        'It has a lamp at the top.',
        'It guides ships.',
      ],
    },
  },
  'semaforo': {'colore': 'verde', 'punteggio': 100, 'motivi': []},
};
const _caso = {
  'id': 'caso-1',
  'titolo': 'La lettera scomparsa',
  'stato': 'nuovo',
  'tema': 'Archivio',
  'intro': 'Una busta vuota è rimasta sulla scrivania.',
  'immagini': {
    'copertina': {'fatta': 0},
    'sfondo': {'fatta': 0},
  },
};

const _schede = [
  ('Enigmi', 'enigmi'),
  ('Catalogo', 'catalogo'),
  ('Segnalati', 'segnalazioni'),
  ('Categorie', 'categorie-proposte'),
  ('Pagella', 'pagella'),
  ('Numeri', 'cruscotto'),
  ('Diagnostica', 'imbuto'),
  ('Giocatori e regali', 'utenti'),
  ('Espansioni', 'espansioni'),
  ('Parole', 'parole-sconosciute'),
  ('Surrexi', 'aethra-servizio-stato'),
  ('Casi Detective', 'casi'),
  ('Rivali di Allusive', 'rivali-calibra'),
  ('Aspetto, premi e negozio', 'aspetto'),
  ('Registro azioni', 'registro'),
  ('Backup', 'backup-elenco'),
  ('Guadagni e pubblicità', 'pubblicita'),
  ('Pareri dei giocatori', 'pareri'),
  ('Interruttori', 'interruttori'),
];

Map<String, dynamic> _dati(String rotta) => switch (rotta) {
      'numerini' => {
          'enigmi': 1,
          'casi': 1,
          'segnalati': 1,
          'imbuto': {'inst': 10, 'gioc': 7, 'trov': 6, 'giorni': 7},
        },
      'enigmi' => {
          'enigmi': [_enigma],
          'conta': {'nuovo': 1},
        },
      'catalogo' => {'enigmi': []},
      'segnalazioni' => {
          'enigmi': {'aehtra-42': _enigma},
          'segnalazioni': [
            {
              'chiave': 'sg:aehtra-42:1',
              'enigma': 'aehtra-42',
              'indizio': 1,
              'testo': _indizi.first,
              'n': 2,
            },
          ],
        },
      'categorie-proposte' => {
          'proposte': [
            {
              'categoria': 'Natura',
              'sottocategoria': 'Coste',
              'parole': ['scoglio'],
            },
          ],
        },
      'pagella' => {
          'settimane': [
            {
              'settimana': '2026-42',
              'creati': 10,
              'approvati': 7,
              'scartati': 2
            },
          ],
        },
      'cruscotto' => {
          'registrati': 12,
          'nuovi7': 3,
          'attivi7': 8,
          'giorni': [
            {'giorno': '2026-10-15', 'partite': 20, 'giocatori': 8},
          ],
          'eta': {
            'fasce': [
              {'id': '25-34', 'nome': '25-34 anni', 'n': 10},
            ],
            'registrati': 12,
            'risposte': 10,
            'sconosciuta': 2,
          },
        },
      'imbuto' => {
          'giorni': 7,
          'totale': {'inst': 10, 'gioc': 7, 'trov': 6},
        },
      'utenti' => {
          'utenti': [
            {
              'nick': 'luna_test',
              'codice': 'AFF-TEST',
              'creato': '2026-10-15',
              'email': 'luna@example.invalid',
              'app': {'livello': 3, 'parole': 12, 'punti': 42, 'monete': 20},
            },
          ],
        },
      'espansioni' => {
          'disponibili': {'piccolo': 5, 'medio': 10, 'grande': 20},
          'pacchetti': [],
        },
      'parole-sconosciute' => {
          'parole': [
            {'parola': 'scoglietto', 'giocatori': 4, 'volte': 6},
          ],
        },
      'aethra-servizio-stato' => {
          'servizio': {'fuori': false},
        },
      'casi' => {
          'casi': [_caso],
          'conta': {'nuovo': 1},
          'produzione': {'pausa': true},
        },
      'rivali-calibra' => {
          'rivali': [
            {
              'id': 'nora',
              'nome': 'Nora',
              'nick': 'nora_test',
              'bio': 'Libraia',
              'punti': 3,
              'partite': 1,
              'vinte': 1,
              'umani': {'partite': 3, 'vinte': 2},
              'livello': 'medio',
              'ritmo': 15,
              'pazienza': 3,
              'precisione': 60,
              'curiosita': 50,
            },
          ],
        },
      'aspetto' => {
          'manifesto': {'regole': {}, 'premi': {}, 'bundle': {}},
          'registro': [],
        },
      'registro' => {
          'azioni': [
            {
              'azione': 'Aperto il catalogo',
              'chi': 'admin_test',
              'quando': 1792051200000,
            },
          ],
        },
      'backup-elenco' => {
          'backup': [
            {
              'data': 'notte-1',
              'quando': '2026-10-15T02:00:00Z',
              'chiavi': {'utenti': 12, 'raccolta': 60},
            },
          ],
        },
      'pubblicita' => {
          'regole': {'guadagni': false},
        },
      'pareri' => {
          'media': 5,
          'totale': 1,
          'nuovi': 1,
          'votati': 1,
          'conta': {'5': 1},
          'pareri': [
            {
              'id': 'p1',
              'nick': 'luna_test',
              'stelle': 5,
              'testo': 'Mi piace il Daily.',
              'lingua': 'it',
              'quando': '2026-10-15T02:00:00Z',
              'stato': 'nuovo',
            },
          ],
        },
      'interruttori' => {
          'sezioni': [
            {'id': 'giochi', 'nome': 'Giochi'},
          ],
          'voci': [
            {
              'id': 'prova',
              'sezione': 'giochi',
              'nome': 'Prova',
              'modificabile': true,
              'acceso': true,
              'cosa': 'Partita di prova',
            },
          ],
        },
      _ => {},
    };

Future<void> _attendi(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
  await t.pump();
  expect(t.takeException(), isNull);
}

Future<void> _tocca(WidgetTester t, String testo) async {
  final voce = find.text(testo).first;
  await t.ensureVisible(voce);
  await t.pump();
  await t.tap(voce);
  await _attendi(t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(caricaFontViste);

  for (final misura in const [Size(320, 568), Size(430, 932)]) {
    final formato = '${misura.width.toInt()}×${misura.height.toInt()}';
    testWidgets('Admin $formato · 42 viste', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = misura;
      t.view.padding = const FakeViewPadding(top: 24, bottom: 16);
      addTearDown(t.view.reset);
      final richieste = <String>[];
      final server = MockClient((r) async {
        final azione = r.url.pathSegments.last;
        if (r.headers['authorization'] == 'Bearer sessione-test') {
          richieste.add(azione);
        }
        final dati = {'ok': true, ..._dati(azione)};
        return http.Response.bytes(
          utf8.encode(jsonEncode(dati)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      addTearDown(server.close);

      // Il motore e i suoi listener vengono caricati una sola volta per formato.
      final gioco = await preparaGioco(t, server: server);
      final regole = gioco.pubblicita.regole.value;
      final visitate = <String>{};
      Future<void> visita(
        String nome,
        Widget Function(Gioco) pagina, {
        String? rotta,
        Future<void> Function(WidgetTester)? verifica,
      }) async {
        debugPrint('Admin $formato · $nome');
        expect(visitate.add(nome), isTrue, reason: 'Vista duplicata: $nome');
        richieste.clear();
        gioco.account
          ..token = 'sessione-test'
          ..admin = true
          ..nick = 'admin_test'
          ..codice = 'AFF-ADM1';
        try {
          final vista = pagina(gioco);
          await t.pumpWidget(MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: temaAffinity,
            locale: Lingua.locale,
            supportedLocales: Lingua.locali,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: vista,
          ));
          await _attendi(t);
          expect(find.byType(vista.runtimeType), findsOneWidget, reason: nome);
          if (rotta != null) expect(richieste, contains(rotta), reason: nome);
          expect(find.byType(ErroreCaricamento), findsNothing, reason: nome);
          if (verifica != null) await verifica(t);
          await osservaVista(t, 'admin', nome);
          expect(t.takeException(), isNull, reason: nome);
        } finally {
          await t.pumpWidget(const SizedBox.shrink());
          await t.pump(const Duration(minutes: 2));
          gioco.pubblicita.regole.value = regole;
          expect(t.takeException(), isNull, reason: 'Chiusura $nome');
        }
      }

      await visita(
        'Centro di controllo',
        (g) => SchermataAdmin(gioco: g),
        rotta: 'numerini',
        verifica: (t) async {
          expect(find.text('Centro di controllo'), findsOneWidget);
        },
      );
      for (final (indice, (titolo, rotta)) in _schede.indexed) {
        await visita(
          titolo,
          (g) =>
              SchermataAdmin(gioco: g, dettaglio: true, schedaIniziale: indice),
          rotta: rotta,
          verifica: (t) async {
            expect(find.text(titolo), findsWidgets);
            if (indice == 5 || indice == 6) {
              final lista = find.byType(Scrollable).first;
              for (final tipo in indice == 5
                  ? [PannelloEtaAdmin]
                  : [PannelloNuoviGiocatori, PannelloLinkSfida]) {
                await t.scrollUntilVisible(
                  find.byType(tipo),
                  200,
                  scrollable: lista,
                );
                await _attendi(t);
                expect(find.byType(tipo), findsOneWidget);
              }
            }
            if (indice == 12) {
              final rivale = find.text('@nora_test');
              await t.scrollUntilVisible(rivale, 150,
                  scrollable: find.byType(Scrollable).first);
              await _attendi(t);
              expect(rivale, findsOneWidget);
              expect(find.textContaining('Contro giocatori: 2 vinte su 3'),
                  findsOneWidget);
            }
            if (indice == 13) expect(find.byType(StudioAdmin), findsOneWidget);
            if (indice == 16)
              expect(find.text('Guadagni SPENTI'), findsOneWidget);
          },
        );
      }

      for (final (azione, destinazione) in [
        ('Importa file JSON', 'Importa enigmi (file JSON)'),
        ('Crea con ricerca', 'Cerca e crea'),
        ('Una alla volta', 'Enigma 1 di 1'),
      ]) {
        await visita(
          azione,
          (g) => SchermataAdmin(gioco: g, dettaglio: true),
          rotta: 'enigmi',
          verifica: (t) async {
            // Il primo pulsante esce dalla lista durante lo scorrimento.
            final barra = find
                .byWidgetPredicate((w) =>
                    w is Scrollable && w.axisDirection == AxisDirection.right)
                .first;
            await t.scrollUntilVisible(find.text(azione), 120,
                scrollable: barra);
            await _tocca(t, azione);
            expect(find.text(destinazione), findsOneWidget);
            if (azione == 'Una alla volta') {
              await _tocca(t, 'Vedi le 2 lingue affiancate');
              expect(find.text('Nascondi le lingue'), findsOneWidget);
            }
          },
        );
      }
      for (final (tab, contenuto) in [
        ('Home e avvisi', 'Nuovo avviso'),
        ('Immagini', 'Scene, copertine e pulsanti rotondi'),
        ('Scritte', Scritte.catalogo.first.originale),
        ('Regole', 'Frase tradotta'),
        ('Registro', 'Ancora nessuna modifica.'),
      ]) {
        await visita(
          'Aspetto · $tab',
          (g) => SchermataAdmin(gioco: g, dettaglio: true, schedaIniziale: 13),
          verifica: (t) async {
            await _tocca(t, tab);
            if (tab == 'Immagini') {
              for (var i = 0;
                  i < 20 && find.text(contenuto).evaluate().isEmpty;
                  i++) {
                await t.runAsync(
                  () => Future<void>.delayed(const Duration(milliseconds: 25)),
                );
                await t.pump();
              }
            }
            expect(find.text(contenuto), findsWidgets);
          },
        );
      }
      for (final (tab, azione) in [
        ('Avvisi', 'Nuovo avviso'),
        ('Pagine', 'Nuova pagina'),
        ('Ordine', 'Salva questo ordine'),
        ('Prezzi e premi', 'Prezzi'),
      ]) {
        await visita(
          'Contenuti · $tab',
          (g) => Scaffold(
            body: SafeArea(
              child: ContenutiAdmin(gioco: g, regoleProva: const {}),
            ),
          ),
          verifica: (t) async {
            if (tab != 'Avvisi') await _tocca(t, tab);
            expect(find.text(azione), findsWidgets);
            if (tab == 'Avvisi' || tab == 'Pagine') {
              await _tocca(t, azione);
              expect(
                find.descendant(
                  of: find.byType(AppBar),
                  matching: find.text(azione),
                ),
                findsOneWidget,
              );
            }
          },
        );
      }
      await visita(
        'Editor immagine',
        (g) => EditorImmagine(
            gioco: g, percorso: 'assets/grafica/arte/arena.webp'),
      );
      await visita(
        'Editor scritta',
        (g) => EditorScritta(gioco: g, voce: Scritte.catalogo.first),
      );
      await visita('Editor premio', (g) => EditorPremio(gioco: g));
      await visita('Editor skin', (g) => EditorSkin(gioco: g));
      await visita('Editor bundle', (g) => EditorBundle(gioco: g));
      for (final tipo in ['sfondo', 'ritratto']) {
        await visita(
            'Editor scena · $tipo', (g) => EditorScena(gioco: g, tipo: tipo));
      }
      await visita(
        'Copertine',
        (g) => SchermataCopertineCasi(
          gioco: g,
          prova: const {
            'casi': [_caso],
          },
          immaginiProva: const {},
        ),
      );
      await visita('Studio VFX', (_) => const StudioVfx());
      await visita(
        'Prova alla cieca',
        (g) => RevisioneCieca(gioco: g, enigma: _enigma),
      );
      expect(visitate, hasLength(42), reason: formato);
    });
  }
}
