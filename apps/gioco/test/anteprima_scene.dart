import 'package:affinity/servizi/account.dart' show Regalo;
import 'package:affinity/widget/regali.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/widget/replay_sfide.dart';
// Ingresso separato per la prova Flutter Web. Solo dati locali fittizi.
// flutter build web -t test/anteprima_scene.dart --no-web-resources-cdn
// Suddividere affinita.bin in .0 e .1 come per il gioco web.
import 'package:affinity/schermate/osservatorio.dart';
import 'package:affinity/schermate/prova.dart';
import 'package:affinity/schermate/archivio_daily.dart';
import 'package:affinity/widget/trionfo.dart';
import 'package:affinity/widget/pista_duello.dart';
import 'package:affinity/widget/volto_duello.dart';
import 'package:affinity/widget/scultura_3d.dart';
import 'package:affinity/servizi/effetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:motore_gioco/motore_gioco.dart' show Modo;
import 'package:affinity/tema.dart';
import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/schermate/lega.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/schermate/minigiochi.dart' show apriForziere;
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/servizi/premi.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/ritmo.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'package:affinity/widget/sblocco_raro.dart';
import 'package:affinity/widget/collezione.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await http.runWithClient(() async {
    SharedPreferences.setMockInitialValues({
      'affinity-intro': true,
      'affinity-tutorial': true,
      'affinity-guida-barra': true,
      'pub-regole': '{"guadagni":false}'
    });
    await Lingua.scegli('it');
    await GraficaNuova.carica();
    final g = await Gioco.carica();
    Ritmo.avvia();
    g.progressi.partite = 10;
    g.progressi.recordSerie = 365;
    g.progressi.serieDaily = 12;
    g.progressi.posseduti.addAll(
        ['orbe_fenice', 'orbe_ghiaccio', 'coppa_party_oro', 'trofeo_corvo']);
    g.progressi.modi['raccolta'] = {
      'complete': [
        'Cielo, luce e orientamento',
        'Viaggi e grandi distanze',
        'Musica e strumenti'
      ]
    };
    g.progressi.ritratto = 'avatar_gatta_astronauta';
    g.progressi.monete = 2400;
    g.progressi.premiStudio = {
      premiTrofei.first.id: 10,
      premiTrofei[1].id: 100
    };
    g.progressi.accessoUltimo = Progressi.giorno(DateTime.now());
    await g.prefs.setInt(
        'affinity-percorso-${g.account.codice}-solo', g.catalogo.solo.length);
    Gioco.statoMotore.value = null;
    Gioco.pcPerProva = false;
    runApp(Anteprima(g));
  }, () => MockClient((_) async => http.Response('{}', 503)));
}

const nomi = [
  'Home',
  'Partita',
  'Ruota',
  'Forziere',
  'Trofei',
  'Profilo',
  'Negozio',
  'Sblocco',
  'Avventura',
  'Svela',
  'Orbe base',
  'Lega',
  'Osservatorio',
  'Infinity',
  'Archivio Daily',
  'Visita a Vega',
  'Rimonta',
  'Battaglia',
  'Torneo',
  'Ultimi secondi',
  'Due contro due',
  'Regalo'
];

class Anteprima extends StatefulWidget {
  const Anteprima(this.g);
  final Gioco g;
  @override
  State<Anteprima> createState() => _Stato();
}

class _Stato extends State<Anteprima> {
  late final g = widget.g;
  int indice = (int.tryParse(Uri.base.queryParameters['scena'] ?? '') ?? 0)
      .clamp(0, nomi.length - 1);
  bool eco = false;
  int id = 0;
  void imposta() {
    g.progressi.gradoIndice = indice == 13
        ? 9
        : indice == 5
            ? 0
            : 3;
    g.progressi.skin = indice == 10 ? 'classico' : 'orbe_fenice';
    applicaAspetto(g.progressi);
    if (indice == 3) g.progressi.forziereGiorno = null;
    if (indice == 2) g.progressi.ruotaGiorno = null;
  }

  @override
  void initState() {
    super.initState();
    imposta();
  }

  Widget schermata() => switch (indice) {
        1 => SchermataPartita(
            gioco: g,
            enigma: g.catalogo.base.firstWhere((e) => e.parola == 'candela'),
            modo: Modo.classic,
            unoSolo: true),
        2 => SchermataRuota(gioco: g),
        3 || 7 || 21 => Palco(g, indice),
        4 => SchermataBacheca(gioco: g, scheda: 2),
        5 => SchermataProfilo(gioco: g),
        6 => SchermataNegozio(gioco: g),
        8 => SchermataAvventura(gioco: g),
        9 => SchermataSvela(gioco: g),
        11 => SchermataLega(gioco: g, prova: const {
            'divisione': 'Oro',
            'membri': [],
            'premi': [150, 80, 40]
          }),
        12 => Osservatorio(sala: SalaPersonale.mia(g.progressi)),
        13 => SchermataProva(gioco: g, esitiProva: const [true, true, true]),
        14 => SchermataArchivioDaily(gioco: g),
        15 => Osservatorio(
              sala: SalaPersonale.visita(const {
            'amico': true,
            'nick': 'vega',
            'gradoIndice': 7,
            'ritratto': 'avatar_volpe',
            'serie': 78
          })!),
        16 => Scaffold(
            body: Cosmo(
                scena: 'arena',
                child: Center(
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.all(14),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          TestataEsito(
                              titolo: 'Hai vinto il duello',
                              vittoria: true,
                              trionfo: const LuceTrionfo(Trionfo.rimonta),
                              volto: voltoInScena(g.progressi.ritratto,
                                  Reazione3D.vittoria, 38),
                              dettaglio: Text('Lyra  100%   ·   Vega  93%',
                                  style: serif(18))),
                          const SizedBox(height: 14),
                          const ReplayDuello(stato: {
                            'vincitore': 'Lyra',
                            'replay': [
                              [2100, 0, 4100],
                              [5400, 2300, 4100],
                              [9500, 2800, 9300],
                              [10800, 8200, 9300],
                              [14200, 10000, 9300]
                            ]
                          }),
                        ]))))),
        17 => SchermataStanze(gioco: g, prova: const {
            'modo': 'battaglia',
            'round': 5,
            'totale': 5,
            'finito': true,
            'vince': 'Lyra',
            'giocatori': [
              {'nick': 'Lyra', 'io': true, 'punti': 24},
              {'nick': 'Vega', 'punti': 21},
              {'nick': 'Ada', 'punti': 18},
              {'nick': 'Orion', 'punti': 15},
              {'nick': 'Maia', 'punti': 9},
            ],
            'esiti': [],
          }),
        18 => Scaffold(
            body: Cosmo(
                scena: 'anfiteatro',
                child: const Center(
                    child: SingleChildScrollView(
                        padding: EdgeInsets.all(16),
                        child: PodioTorneo(io: 'Lyra', t: {
                          'risultato': {
                            'classifica': [
                              {
                                'nick': 'Lyra',
                                'posizione': 1,
                                'premio': 240,
                                'risolti': 5,
                                'punti': 880
                              },
                              {
                                'nick': 'Vega',
                                'posizione': 2,
                                'risolti': 4,
                                'punti': 750
                              },
                              {
                                'nick': 'Ada',
                                'posizione': 3,
                                'risolti': 3,
                                'punti': 615
                              },
                            ]
                          }
                        }))))),
        20 => SchermataStanze(gioco: g, prova: {
            'modo': '2v2',
            'round': 3,
            'totale': 3,
            'finito': true,
            'vince': 'A',
            'giocatori': [
              {'nick': 'Lyra', 'io': true, 'punti': 2, 'squadra': 'A'},
              {'nick': 'Vega', 'punti': 1, 'squadra': 'B'},
              {'nick': 'Ada', 'punti': 2, 'squadra': 'A'},
              {'nick': 'Orion', 'punti': 1, 'squadra': 'B'},
            ],
            'esiti': [
              _turno(0, 37, 48, 74, 54),
              _turno(1, 62, 70, 42, 55),
              _turno(2, 89, 82, 76, 80),
            ],
          }),
        19 => _Lampo(g),
        _ => SchermataHome(gioco: g),
      };
  @override
  Widget build(BuildContext context) => ColoredBox(
      color: const Color(0xff060719),
      child: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 510),
              child: MaterialApp(
                  key: ValueKey(id),
                  theme: temaAffinity,
                  debugShowCheckedModeBanner: false,
                  locale: Lingua.locale,
                  supportedLocales: Lingua.locali,
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  builder: (c, w) => Listener(
                      onPointerDown: (_) => Ritmo.tocco(),
                      child: Column(children: [
                        Material(
                            color: const Color(0xff11132c),
                            child: SafeArea(
                                bottom: false,
                                child: SizedBox(
                                    height: 44,
                                    child: Row(children: [
                                      IconButton(
                                          tooltip: 'Scena precedente',
                                          icon: const Icon(Icons.chevron_left,
                                              color: kOro),
                                          onPressed: () => vai(-1)),
                                      Expanded(
                                          child: TextButton(
                                              onPressed: () => vai(1),
                                              child: Text(nomi[indice],
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 14,
                                                      color: kOro)))),
                                      IconButton(
                                          tooltip: 'Scena successiva',
                                          icon: const Icon(Icons.chevron_right,
                                              color: kOro),
                                          onPressed: () => vai(1)),
                                      TextButton(
                                          onPressed: () {
                                            setState(() => eco = !eco);
                                            GraficaVfx.simula(
                                                calore: eco ? 2 : 0);
                                          },
                                          child: Text(eco ? 'Eco · 2D' : '3D',
                                              style: const TextStyle(
                                                  color: Color(0xff92e2da)))),
                                      IconButton(
                                          tooltip: 'Riprova',
                                          icon: const Icon(Icons.refresh,
                                              size: 19),
                                          onPressed: () => vai(0)),
                                    ])))),
                        Expanded(
                            child: LayoutBuilder(
                                builder: (cx, box) => ClipRect(
                                    child: MediaQuery(
                                        data: MediaQuery.of(cx).copyWith(
                                            size: box.biggest,
                                            padding: EdgeInsets.zero),
                                        child: w!)))),
                      ])),
                  home: Scaffold(
                      body: Center(
                          child: FilledButton(
                              onPressed: () => vai(0),
                              child: Text('Riapri · ${nomi[indice]}')))),
                  onGenerateInitialRoutes: (_) => [
                        MaterialPageRoute(
                            builder: (_) => Scaffold(
                                body: Center(
                                    child: FilledButton(
                                        onPressed: () => vai(0),
                                        child: Text(
                                            'Riapri · ${nomi[indice]}'))))),
                        PageRouteBuilder(
                            transitionDuration: Duration.zero,
                            pageBuilder: (_, a, b) => FocusTraversalGroup(
                                policy: WidgetOrderTraversalPolicy(),
                                child: schermata()))
                      ]))));
  void vai(int delta) {
    setState(() {
      indice = (indice + delta) % nomi.length;
      id++;
      imposta();
    });
  }
}

class Palco extends StatefulWidget {
  const Palco(this.g, this.i);
  final Gioco g;
  final int i;
  @override
  State<Palco> createState() => _Palco();
}

class _Palco extends State<Palco> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) apri();
    });
  }

  void apri() {
    if (widget.i == 3) {
      widget.g.progressi.forziereGiorno = null;
      apriForziere(context, widget.g);
    } else if (widget.i == 21) {
      mostraRegali(
          context, const [Regalo('prova', 120, '', '', gettoni: 2, scudi: 1)]);
    } else {
      mostraSbloccoRaro(context, premiTrofei.last);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: Container(
          decoration: BoxDecoration(
              image: DecorationImage(
                  image: AssetImage(kImgSfondo), fit: BoxFit.cover)),
          child: Center(
              child: FilledButton(
                  onPressed: apri,
                  child: const Text('Rivedi la ricompensa')))));
}

class _Lampo extends StatefulWidget {
  const _Lampo(this.g);
  final Gioco g;
  @override
  State<_Lampo> createState() => _LampoState();
}

class _LampoState extends State<_Lampo> {
  bool vai = false;
  @override
  Widget build(BuildContext context) => vai
      ? SchermataPartita(
          gioco: widget.g,
          enigma:
              widget.g.catalogo.base.firstWhere((e) => e.parola == 'candela'),
          modo: Modo.classic,
          limite: const Duration(seconds: 16),
          unoSolo: true)
      : Scaffold(
          body: Cosmo(
              scena: 'arena',
              child: Center(
                  child: FilledButton.icon(
                      onPressed: () {
                        Effetti.avviaMusica();
                        setState(() => vai = true);
                      },
                      icon: const Icon(Icons.music_note),
                      label: const Text('Gioca con la musica · 16 s')))));
}

Map<String, dynamic> _turno(int round, int io, int ada, int vega, int orion) =>
    {
      'round': round,
      'vince': io + ada > vega + orion ? 'A' : 'B',
      'A': io + ada,
      'B': vega + orion,
      'righe': [
        for (final (nick, squadra, punti) in [
          ('Lyra', 'A', io),
          ('Ada', 'A', ada),
          ('Vega', 'B', vega),
          ('Orion', 'B', orion)
        ])
          {
            'nick': nick,
            'squadra': squadra,
            'contributo': punti,
            'valore': punti
          }
      ]
    };
