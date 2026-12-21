import 'atlante_viste.dart';
import 'dart:convert';

import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/schermate/allenamento_temi.dart';
import 'package:affinity/schermate/altre_modalita.dart';
import 'package:affinity/schermate/archivio_daily.dart';
import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/avventura_espansione.dart';
import 'package:affinity/schermate/bivio.dart';
import 'package:affinity/schermate/categorie.dart';
import 'package:affinity/schermate/costellazione_personale.dart';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/schermate/diario.dart';
import 'package:affinity/schermate/espansioni.dart' show SchermataStorie;
import 'package:affinity/schermate/evento.dart';
import 'package:affinity/schermate/filo.dart';
import 'package:affinity/schermate/infinito.dart';
import 'package:affinity/schermate/mappa.dart';
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/progetto_avventura.dart';
import 'package:affinity/schermate/prova.dart';
import 'package:affinity/schermate/raccolta.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'classica_indizi_test.dart' show preparaGioco;

Future<http.Response> _risposta(http.Request richiesta) async {
  final dati = switch (richiesta.url.pathSegments.lastOrNull) {
    'archivio' => {'giorni': []},
    'casi' => {
        'casi': [
          {'id': 'caso-1', 'titolo': 'L’orologio scomparso', 'lingua': 'it'},
        ],
      },
    'proposte' => {
        'proposte': [
          {
            'parola': 'lanterna',
            'stato': 'approvata',
            'indizi': ['Fa luce.'],
          },
        ],
      },
    'espansioni' => {
        'pacchetti': [
          {
            'id': 'luna',
            'titolo': 'La notte delle stelle',
            'possiede': true,
            'progresso': {
              'premio': true,
              'memoria': {'nome': 'La bussola lunare'},
            },
          },
        ],
      },
    _ => null,
  };
  return http.Response(
    jsonEncode(dati ?? {}),
    dati == null ? 503 : 200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

List<Widget> _racconti(Gioco g) {
  final e = g.catalogo.liberi.first;
  final storia = {
    'scena': 'osservatorio',
    'prologo': 'Cerca una stella nel cielo.',
    'premio': 'La bussola lunare',
    'tappe': [
      {'enigma': e.id, 'titolo': 'La prima stella'},
    ],
    'capitoli': [
      {
        'titolo': 'La notte',
        'tappe': [e.id],
      },
    ],
  };
  final pacchetto = {
    'id': 'luna',
    'titolo': 'La notte delle stelle',
    'stato': 'bozza',
    'avventura': storia,
  };
  return [
    SchermataStorie(
      gioco: g,
      catalogoProva: const [
        {
          'id': 'luna',
          'titolo': 'La notte delle stelle',
          'stato': 'pronto',
          'taglia': 'piccolo',
          'prezzoMonete': 300,
        },
      ],
    ),
    SchermataAvventuraEspansione(
      gioco: g,
      enigmi: [e],
      anteprima: true,
      pacchetto: pacchetto,
    ),
    SchermataProgettoAvventura(gioco: g),
    RevisioneAvventura(
      gioco: g,
      id: 'luna',
      datiProva: {
        'pacchetto': pacchetto,
        'avventura': storia,
        'enigmi': [e.toJson()],
        'stati': {e.id: 'nuovo'},
      },
    ),
    SchermataDetective(gioco: g),
    SchermataDiario(
      gioco: g,
      prova: const [
        {
          'quando': 1760000000000,
          'lingua': 'it',
          'testo': 'Una nuova scoperta.',
        },
      ],
    ),
  ];
}

List<Widget> _progressi(Gioco g) {
  final e = g.catalogo.liberi.first;
  g.progressi.risolti.add(e.id);
  g.progressi.storico.add({
    'p': e.parola,
    'r': true,
    'm': 'classic',
    'i': 2,
    't': 3,
    's': 42,
    'q': '2026-01-15T14:30:00',
  });
  return [
    SchermataRaccolta(gioco: g),
    CostellazionePersonale(gioco: g),
    SchermataCostellazioni(gioco: g),
    SchermataParole(gioco: g),
    SchermataStorico(gioco: g),
    SchermataMappa(
      gioco: g,
      prova: {
        'parole': {
          e.parolaItaliana: {'c': 5, 's': true, 'chi': 'Luna'},
        },
      },
    ),
    SchermataProva(gioco: g, esitiProva: const [true, null, null]),
  ];
}

// Questi riquadri sono ospitati da pagine scorrevoli nell'app.
Widget _riquadro(Widget figlio) => Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: figlio,
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(caricaFontViste);

  final gruppi = <String, List<Widget> Function(Gioco)>{
    'Modalità e allenamento': (g) => [
          SchermataAltreModalita(gioco: g),
          SchermataArchivioDaily(gioco: g),
          SchermataCategorie(gioco: g),
          SchermataAllenamento(gioco: g),
          Allenamento(
            gioco: g,
            enigma: primoEnigma,
            titolo: 'Allenamento',
            esci: () {},
            azioni: (_) => const SizedBox.shrink(),
          ),
          SchermataEvento((
            id: 'cielo',
            titolo: 'La notte delle stelle',
            fine: DateTime.now().toUtc().add(const Duration(days: 2)),
            descrizione: 'Risolvi la parola di oggi.',
            modo: 'Daily',
            premio: 10,
          )),
        ],
    'Minigiochi': (g) => [
          SchermataMinigiochi(gioco: g),
          SchermataCatena(gioco: g),
          SchermataIntruso(gioco: g),
          SchermataOrdina(gioco: g),
          SchermataPonte(gioco: g),
          SchermataBivio(gioco: g),
        ],
    'Avventura e sfide': (g) => [
          SchermataAvventura(gioco: g),
          SchermataSvela(gioco: g),
          SchermataFilo(gioco: g),
          SchermataInfinito(gioco: g),
          SchermataContrario(gioco: g),
          SchermataDuello(gioco: g, classificata: false),
        ],
    'Racconti e indagini': _racconti,
    'Progressi e raccolta': _progressi,
    'Proposte e riquadri': (g) {
      g.account.token = 'locale';
      return [
        SchermataCreaEnigma(gioco: g),
        SchermataMieProposte(gioco: g),
        InvitoBivio(gioco: g),
        ProgressiAllenamento(gioco: g),
        const BarraAllenamento(tema: 'Natura', stat: null),
        MemorieEspansioni(gioco: g),
      ];
    },
  };

  for (final gruppo in gruppi.entries) {
    testWidgets('${gruppo.key} a 320×568 e 430×932', (t) async {
      addTearDown(t.view.reset);
      t.view.devicePixelRatio = 1;
      final server = MockClient(_risposta);
      addTearDown(server.close);
      final g = await preparaGioco(t, server: server);
      await http.runWithClient(() async {
        for (final vista in gruppo.value(g)) {
          final pagina = switch (vista) {
            InvitoBivio() ||
            ProgressiAllenamento() ||
            BarraAllenamento() ||
            MemorieEspansioni() =>
              _riquadro(vista),
            _ => vista,
          };
          for (final dimensione in const [Size(320, 568), Size(430, 932)]) {
            final motivo = '${vista.runtimeType} a $dimensione';
            t.view.physicalSize = dimensione;
            try {
              await t.pumpWidget(
                MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: temaAffinity,
                    locale: Lingua.locale,
                    supportedLocales: Lingua.locali,
                    localizationsDelegates:
                        GlobalMaterialLocalizations.delegates,
                    home: pagina),
              );
              await t.pump();
              await t.pump(const Duration(seconds: 1));
              await t.pump();
              expect(t.takeException(), isNull, reason: motivo);
              expect(find.byWidget(vista), findsOneWidget, reason: motivo);
              await osservaVista(t, 'percorsi', vista.runtimeType.toString());
              expect(
                t.getSize(find.byWidget(pagina)),
                dimensione,
                reason: motivo,
              );
              expect(find.byType(Text), findsWidgets, reason: motivo);
              if (vista is SchermataMieProposte) {
                expect(
                  find.textContaining('lanterna'),
                  findsOneWidget,
                  reason: motivo,
                );
              }
              if (vista is MemorieEspansioni) {
                expect(
                  find.text('La bussola lunare'),
                  findsOneWidget,
                  reason: motivo,
                );
              }
            } finally {
              await t.pumpWidget(const SizedBox.shrink());
              await t.pump(const Duration(minutes: 2));
            }
            expect(t.takeException(), isNull, reason: motivo);
          }
        }
      }, () => server);
    });
  }
}
