import 'dart:async';
import 'dart:convert';

import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets(
      'Rete lenta, pausa e chiusura non accodano letture né mostrano dati scaduti',
      (t) async {
    final transizione = t.binding.handleAppLifecycleStateChanged;
    transizione(AppLifecycleState.resumed);
    final richieste = <Completer<int>>[];
    final ricevute = <int>[];
    final ciclo = CicloMultiplayer(const Duration(seconds: 2), (c) async {
      final dato = await c.leggi(() {
        final risposta = Completer<int>();
        richieste.add(risposta);
        return risposta.future;
      });
      if (dato != null) ricevute.add(dato);
    }, subito: true);
    addTearDown(() {
      ciclo.cancel();
      transizione(AppLifecycleState.resumed);
    });
    await t.pump(const Duration(seconds: 8));
    expect(richieste, hasLength(1));
    transizione(AppLifecycleState.inactive);
    transizione(AppLifecycleState.resumed);
    expect(richieste, hasLength(1));
    richieste.first.complete(1);
    await t.pump();
    expect(ricevute, isEmpty);
    expect(richieste, hasLength(2));
    richieste.last.complete(2);
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(ricevute, [2]);
    expect(richieste, hasLength(3));
    transizione(AppLifecycleState.inactive);
    richieste.last.complete(3);
    await t.pump(const Duration(seconds: 10));
    expect(ricevute, [2]);
    expect(richieste, hasLength(3));
    transizione(AppLifecycleState.resumed);
    expect(richieste, hasLength(4));
    ciclo.cancel();
    richieste.last.complete(4);
    await t.pump(const Duration(seconds: 10));
    expect(ricevute, [2]);
    expect(richieste, hasLength(4));
  });

  testWidgets('Un duello chiuso non invia la mossa rimasta in coda', (t) async {
    final prima = Completer<http.Response>();
    var mosse = 0;
    final gara = <String, dynamic>{
      'codice': '3210',
      'creato': DateTime.now().millisecondsSinceEpoch,
      'iniziato': true,
      'vincitore': '',
      'io': {'nick': 'vega', 'best': 0},
      'avversario': {'nick': 'lira', 'best': 0},
    };
    http.Response stato() => http.Response(jsonEncode({'duello': gara}), 200);
    final gioco = await apriVista(t, 'it', (g) {
      gara['enigma'] = g.catalogo.liberi.first.id;
      return SchermataDuello(gioco: g, codiceInvito: '3210');
    }, (r) async {
      if (r.url.path.endsWith('/duello-mossa')) {
        mosse++;
        if (mosse == 1) return prima.future;
      }
      return stato();
    }, registrato: true);
    t.view.physicalSize = const Size(430, 932);
    await t.pump(const Duration(seconds: 1));
    final partita = t.widget<SchermataPartita>(find.byType(SchermataPartita));
    final turno = Partita(partita.enigma, gioco.sasd);
    partita.onMossa!(turno..prova('mare'));
    partita.onMossa!(turno..prova('cielo'));
    await t.pump();
    expect(mosse, 1);
    final duello = t.state(find.byType(SchermataDuello, skipOffstage: false));
    await t.pumpWidget(const SizedBox());
    expect(duello.mounted, isFalse);
    expect(mosse, 1);
    prima.complete(stato());
    await t.pump(const Duration(seconds: 5));
    expect(mosse, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Il cambio di sessione chiude il duello senza inviare una resa a nome del nuovo account',
      (t) async {
    final richieste = <String>[];
    final gara = <String, dynamic>{
      'codice': '3210',
      'creato': DateTime.now().millisecondsSinceEpoch,
      'iniziato': true,
      'vincitore': '',
      'io': {'nick': 'vega', 'best': 0},
      'avversario': {'nick': 'lira', 'best': 0},
    };
    final gioco = await apriVista(t, 'it', (g) {
      gara['enigma'] = g.catalogo.liberi.first.id;
      return SchermataDuello(gioco: g, codiceInvito: '3210');
    }, (r) async {
      if (r.url.path.contains('/duello-'))
        richieste.add(r.url.pathSegments.last);
      return http.Response(jsonEncode({'duello': gara}), 200);
    }, registrato: true);
    t.view.physicalSize = const Size(430, 932);
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(SchermataPartita), findsOneWidget);
    expect(richieste, contains('duello-stato'));
    richieste.clear();
    gioco.account.token = 'altra-sessione';
    await t.pump(const Duration(seconds: 2));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(SchermataPartita), findsNothing);
    expect(find.byType(SchermataDuello), findsOneWidget);
    expect(richieste, isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  for (final (stato, errore, atteso) in [
    (503, 'Servizio temporaneamente non disponibile.', '12345'),
    (404, 'Stanza non trovata o scaduta.', null),
  ]) {
    testWidgets('Ripresa stanza dopo HTTP $stato', (t) async {
      var tentativi = 0;
      final gioco = await apriVista(t, 'it', (g) {
        unawaited(g.prefs.setString(SchermataStanze.chiaveRipresa(g),
            '12345|${DateTime.now().millisecondsSinceEpoch}'));
        return SchermataStanze(gioco: g, codiceIniziale: '12345');
      }, (r) async {
        if (r.url.path.endsWith('/stanza-entra')) tentativi++;
        return http.Response(jsonEncode({'errore': errore}), stato);
      }, registrato: true);
      expect(tentativi, 1);
      expect(SchermataStanze.salvata(gioco), atteso);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  for (final modo in ['2v2', 'battaglia']) {
    testWidgets(
        '$modo al rientro apre il prossimo round, non quello già risolto',
        (t) async {
      final io = {
        'nick': 'uno',
        'squadra': 'A',
        'punti': 1,
        'io': true,
        'risolta': true
      };
      final stanza = <String, dynamic>{
        'modo': modo,
        'codice': '12345',
        'round': 0,
        'finito': false,
        'attesa': 0,
        'resta': 100,
        'totale': modo == '2v2' ? 3 : 5,
        'giocatori': [
          io,
          {'nick': 'due', 'squadra': 'B', 'punti': 0},
          {'nick': 'tre', 'squadra': 'A', 'punti': 0},
          {'nick': 'quattro', 'squadra': 'B', 'punti': 0},
        ]
      };
      final gioco = await apriVista(t, 'it', (g) {
        stanza['enigma'] = g.catalogo.liberi.first.id;
        return SchermataStanze(gioco: g, codiceIniziale: '12345');
      },
          (r) async =>
              http.Response(jsonEncode({'ok': true, 'stanza': stanza}), 200),
          registrato: true);
      t.view.physicalSize = const Size(430, 932);
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(BarraStanza), findsNothing);
      stanza['round'] = 1;
      stanza['enigma'] = gioco.catalogo.liberi.last.id;
      io['risolta'] = false;
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(BarraStanza), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
