import 'atlante_viste.dart';
import 'dart:async';

import 'package:affinity/schermate/aggiorna_app.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/crediti.dart';
import 'package:affinity/schermate/espansioni.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/schermate/intro.dart';
import 'package:affinity/schermate/manutenzione.dart';
import 'package:affinity/schermate/modalita_hub.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/novita.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/schermate/sblocco_classica.dart';
import 'package:affinity/schermate/sblocco_classificata.dart';
import 'package:affinity/schermate/stagione.dart';
import 'package:affinity/schermate/tutorial.dart';
import 'package:affinity/servizi/contenuti_server.dart' show ContenutiServer;
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/indirizzo_server.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart' show temaAffinity;
import 'package:affinity/widget/sigillo_stellare.dart' show Emblema;
import 'package:affinity/widget/tastiera.dart' show Tastiera;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'classica_indizi_test.dart' show preparaGioco;

Future<http.Response> _risposta(http.Request r) async {
  final corpo = switch (r.url.path) {
    '/api/stagioni' =>
      '{"stagioni":[{"mese":"2026-10","primi":[{"pos":1,"nick":"luna","punti":75}]}],"totale":1}',
    '/api/modalita-settimana' =>
      '{"version":1,"attivo":true,"modalita":"daily","testo":"Daily"}',
    '/api/pubblicita' => '{"guadagni":true}',
    _ => '{}',
  };
  return http.Response(
    corpo,
    200,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(caricaFontViste);

  for (final dimensioni in const [Size(320, 568), Size(430, 932)]) {
    testWidgets('Viste base Allusive $dimensioni', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = dimensioni;
      addTearDown(t.view.reset);
      final percorsi = PathProviderPlatform.instance;
      final apri = ContenutiServer.apri;
      final stato = Gioco.statoMotore.value;
      final riprova = Gioco.riprovaMotore;
      final sala = SchermataHome.salaCeleste;
      final avviso = manutenzione.value;
      final server = MockClient(_risposta);
      addTearDown(() {
        server.close();
        manutenzione.value = avviso;
        SchermataHome.salaCeleste = sala;
        Gioco.statoMotore.value = stato;
        Gioco.riprovaMotore = riprova;
        ContenutiServer.apri = apri;
        PathProviderPlatform.instance = percorsi;
      });

      await http.runWithClient(() async {
        final g = await preparaGioco(t, server: server);
        // Il motore resta locale per tutta la prova. Ogni vista ha un suo
        // Navigator e viene smontata prima di costruire la successiva.
        Future<void> vista(
          Widget pagina, {
          Type? tipo,
          String? nome,
          Future<void> Function()? verifica,
        }) async {
          final etichetta = nome ?? (tipo ?? pagina.runtimeType).toString();
          debugPrint('Base $dimensioni · $etichetta');
          try {
            await t.pumpWidget(
              MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: temaAffinity,
                locale: Lingua.locale,
                supportedLocales: Lingua.locali,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                home: pagina,
              ),
            );
            await t.pump();
            await t.pump(const Duration(seconds: 1));
            expect(t.takeException(), isNull, reason: etichetta);
            expect(
              find.byType(tipo ?? pagina.runtimeType),
              findsOneWidget,
              reason: etichetta,
            );
            if (verifica != null) await verifica();
            if (pagina is! Scaffold) await osservaVista(t, 'base', etichetta);
            expect(t.takeException(), isNull, reason: etichetta);
          } finally {
            await t.pumpWidget(const SizedBox.shrink());
            await t.pump(const Duration(minutes: 2));
            expect(t.takeException(), isNull, reason: 'Chiusura $etichetta');
          }
        }

        await vista(
          AggiornaApp(
            testo: 'È disponibile una nuova versione di Allusive.',
            continua: () {},
            apri: () async {},
          ),
        );
        manutenzione.value = AvvisoManutenzione(
          'Manutenzione in corso',
          DateTime(2030, 1, 1, 18),
          const Duration(minutes: 10),
          () async {},
        );
        await vista(
          const Manutenzione(child: SizedBox.shrink()),
          verifica: () async {
            expect(find.text('Manutenzione in corso'), findsOneWidget);
          },
        );
        manutenzione.value = null;
        await vista(SchermataBenvenuto(gioco: g));
        await vista(
          Scaffold(
            body: InvitoAccount(
              g,
              'Accedi per conservare i progressi.',
              arte: 'atlante',
            ),
          ),
          tipo: InvitoAccount,
        );
        await vista(
          SchermataIntro(
            gioco: g,
            dopo: SchermataHome(gioco: g),
          ),
        );
        await vista(SchermataTutorial(gioco: g));
        await vista(const SchermataCrediti());
        await vista(
          const SchermataNovita(
            voci: [
              'Le spiegazioni degli indizi sono disponibili a fine partita.',
              'Consulta i risultati delle stagioni precedenti.',
            ],
          ),
        );
        await vista(SchermataImpostazioni(gioco: g));
        await vista(
          SchermataModalita(gioco: g),
          verifica: () async {
            expect(find.byType(EvidenzaSettimana), findsOneWidget);
          },
        );
        await vista(
          SchermataNegozio(gioco: g),
          verifica: () async {
            expect(find.byType(Intestazione), findsOneWidget);
          },
        );
        await vista(
          Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                EspansioniNegozio(
                  gioco: g,
                  catalogoProva: const [
                    {
                      'id': 'atlante',
                      'titolo': 'Atlante delle stelle',
                      'taglia': 'piccolo',
                      'possiede': true,
                      'numeroEnigmi': 10,
                    },
                  ],
                ),
              ],
            ),
          ),
          tipo: EspansioniNegozio,
        );
        await vista(SchermataRuota(gioco: g));
        await vista(SchermataStagione(gioco: g));
        await vista(
          SchermataArchivio(gioco: g),
          verifica: () async {
            expect(find.textContaining('2026-10'), findsOneWidget);
          },
        );

        final enigma = g.catalogo.base.firstWhere(
          (e) => e.spiegazioni.length == 5,
        );
        await vista(
          SchermataPartita(
            gioco: g,
            enigma: enigma,
            modo: Modo.classic,
            classica: true,
          ),
          verifica: () async {
            final tastiera = find.byType(Tastiera);
            final campo = find.bySemanticsLabel(tr('Parola scritta'));
            // Nessuno scorrimento preventivo: devono essere visibili all'apertura.
            void verificaComandi(String testo) {
              final r = t.getRect(campo);
              expect(r.top, greaterThanOrEqualTo(0));
              expect(
                  r.bottom, lessThanOrEqualTo(t.getTopLeft(tastiera).dy + .1));
              expect(find.text(testo).hitTestable(), findsOneWidget);
              for (final nome in ['Indizio', 'Rivela', 'Salta']) {
                final etichetta = find.text(tr(nome));
                expect(etichetta.hitTestable(), findsOneWidget, reason: nome);
                final azione = find
                    .ancestor(
                      of: etichetta,
                      matching: find.byType(InkWell),
                    )
                    .first;
                final area = t.getRect(azione);
                expect(area.top, greaterThanOrEqualTo(0), reason: nome);
                expect(area.bottom, lessThanOrEqualTo(r.top + .1),
                    reason: nome);
                expect(t.widget<InkWell>(azione).onTap, isNotNull,
                    reason: nome);
              }
            }

            verificaComandi(tr('Inserisci una parola…'));
            expect(
                find.text(enigma.indizi.first).hitTestable(), findsOneWidget);
            for (final lettera in ['c', 'a']) {
              await t.tap(
                  find.descendant(of: tastiera, matching: find.text(lettera)));
              await t.pump();
            }
            verificaComandi('ca');
            final tasti = t.widget<Tastiera>(tastiera);
            tasti.onCancella();
            tasti.onCancella();
            await t.pump();
            verificaComandi(tr('Inserisci una parola…'));
          },
        );
        for (final vinta in [true, false]) {
          final p = Partita(enigma, g.sasd);
          if (vinta) {
            p.prova(enigma.parola);
          } else {
            p.arrenditi();
          }
          await vista(
            const Scaffold(),
            nome: 'Fine partita, vinta $vinta',
            verifica: () async {
              final context = t.element(find.byType(Scaffold));
              unawaited(mostraFineGioco(context, p, g, const Ricompensa()));
              await t.pump();
              await t.pump(const Duration(seconds: 1));
              expect(find.byType(PercheIndizi), findsOneWidget);
              await osservaVista(t, 'base', 'Fine partita, vinta $vinta');
              if (vinta) {
                final titolo = find.text(tr('Perché questi indizi?'));
                await t.ensureVisible(titolo);
                await t.pump();
                await t.tap(titolo);
                await t.pump();
                await t.pump(const Duration(milliseconds: 500));
              }
              for (final testo in enigma.spiegazioni) {
                final riga = find.text(testo);
                expect(riga, findsOneWidget);
                await t.ensureVisible(riga);
                await t.pump();
                expect(
                  t.getBottomRight(riga).dy,
                  lessThanOrEqualTo(dimensioni.height + .1),
                );
              }
              await osservaVista(t, 'base', 'Spiegazioni, vinta $vinta');
              Navigator.of(context).pop(false);
              await t.pump();
              await t.pump(const Duration(milliseconds: 600));
              expect(find.byType(PercheIndizi), findsNothing);
            },
          );
        }
        await vista(
          SbloccoClassica(
            parole: [
              for (final id in g.catalogo.solo) g.catalogo.perId(id)!.parola,
            ],
            onCerca: () {},
            onHome: () {},
            onRiepilogo: () {},
          ),
          verifica: () async {
            await t.pump(SbloccoClassica.durata);
            await t.pump();
          },
        );
        String? concluso;
        await vista(
          SbloccoClassificata(
            percorso: 'prova',
            concludi: (id) => concluso = id,
            builder: (_, tempo, completa) => Scaffold(
              body: Center(
                child: OrbeInFormazione(
                  tempo: tempo,
                  gruppo: 0,
                  evoluta: true,
                  scena: 'arena',
                  segno: Emblema.arena,
                  colore: Colors.amber,
                ),
              ),
            ),
          ),
          verifica: () async {
            await t.pump(const Duration(seconds: 7));
            await t.pump(const Duration(seconds: 8));
            expect(find.byType(OrbeInFormazione), findsOneWidget);
            expect(concluso, 'prova');
          },
        );
        for (final celeste in [false, true]) {
          SchermataHome.salaCeleste = celeste;
          await vista(SchermataHome(gioco: g), nome: 'Home celeste $celeste');
        }
      }, () => server);
    });
  }
}
