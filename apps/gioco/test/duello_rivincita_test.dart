import 'dart:async';
import 'dart:convert';

import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('Ripresa: serie e rivincita amichevole dopo una classificata',
      (t) async {
    final creato = DateTime.now().millisecondsSinceEpoch;
    const precedente = 'gen-90533265dc77f668c23f';
    final inviti = <Map>[];
    final server = MockClient((req) async {
      final rotta = req.url.pathSegments.last;
      if (rotta == 'duello-rivincita') inviti.add(jsonDecode(req.body) as Map);
      if (rotta != 'duello-stato' && rotta != 'duello-rivincita')
        return http.Response('{}', 200);
      final nuovo = inviti.isNotEmpty;
      return http.Response(
          jsonEncode({
            'duello': {
              'codice': nuovo ? '5678' : '1234',
              'creato': creato,
              'enigma': nuovo ? inviti.single['enigma'] : precedente,
              'iniziato': true,
              'vincitore': nuovo ? '' : 'vega',
              'rivincitaDisponibile': true,
              'serie': {'io': nuovo ? 2 : 1, 'rivale': 1},
              'io': {'nick': 'vega', 'best': 0},
              'avversario': {'nick': 'lira', 'best': 0},
            }
          }),
          200);
    });
    final g = await preparaGioco(t, server: server);
    g.account.token = 'prova';
    g.account.nick = 'vega';
    await g.prefs.setString(
        SchermataDuello.chiaveRipresa(g),
        jsonEncode({
          'codice': '1234',
          'creato': creato,
          'enigma': precedente,
          'classificata': true,
        }));
    await t.pumpWidget(MaterialApp(
        theme: temaAffinity, home: SchermataDuello(gioco: g, riprendi: true)));
    Future<void> avanza() async {
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 90));
      }
    }

    await avanza();
    expect(find.text('2–1 per te'), findsOneWidget);
    await t.tap(find.text('Rivincita amichevole'));
    await avanza();
    expect(inviti.single['codice'], '1234');
    expect(inviti.single['enigma'], isNot(precedente));
    expect(find.byType(SchermataPartita), findsOneWidget);
    final ripresa = SchermataDuello.salvato(g)!;
    expect(ripresa['codice'], '5678');
    expect(ripresa['amichevole'], true);
    expect(ripresa['classificata'], false);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  for (final caso in [
    'annullato',
    'accettato',
    'errore',
    'uscita',
    'risposta persa'
  ]) {
    testWidgets('Annullamento invito con lettura in volo: $caso', (t) async {
      final creato = DateTime.now().millisecondsSinceEpoch;
      final duello = {
        'codice': '1234',
        'creato': creato,
        'enigma': 'gen-90533265dc77f668c23f',
        'iniziato': false,
        'invitato': 'lira',
        'io': {'nick': 'vega', 'best': 0},
      };
      final iniziato = {
        ...duello,
        'iniziato': true,
        'avversario': {'nick': 'lira', 'best': 0}
      };
      http.Response risposta(Map dati) => http.Response(jsonEncode(dati), 200);
      final lettura = Completer<http.Response>();
      final annullamento = Completer<http.Response>();
      final annullati = <Map>[];
      var letture = 0;
      final server = MockClient((req) async {
        switch (req.url.pathSegments.last) {
          case 'duello-invita':
            return risposta({'duello': duello});
          case 'duello-stato':
            if (++letture == 1) return lettura.future;
            if (caso == 'risposta persa') {
              return risposta({
                'duello': {...duello, 'annullato': true, 'rifiutato': true}
              });
            }
            return risposta(
                {'duello': caso == 'accettato' ? iniziato : duello});
          case 'duello-annulla':
            annullati.add(jsonDecode(req.body) as Map);
            return annullamento.future;
          default:
            return risposta({});
        }
      });
      final g = await preparaGioco(t, server: server);
      g.account.token = 'prova';
      g.account.nick = 'vega';
      await t.pumpWidget(MaterialApp(
          theme: temaAffinity,
          home: SchermataDuello(
              gioco: g, invita: 'lira', amichevole: caso != 'uscita')));
      await t.pump();
      await t.pump(const Duration(seconds: 2));
      expect(letture, 1);
      expect(find.text('Ho invitato @lira'), findsOneWidget);
      if (caso == 'uscita') {
        await t.pumpWidget(const SizedBox());
      } else {
        await t.tap(find.text('Annulla'));
        await t.tap(find.text('Annulla'));
      }
      await t.pump();
      expect(annullati.single['codice'], '1234');
      expect(annullati.single['creato'], creato);
      lettura.complete(risposta({'duello': iniziato}));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(SchermataPartita), findsNothing);
      annullamento.complete(caso == 'errore' || caso == 'risposta persa'
          ? http.Response('{"errore":"Errore di prova"}', 503)
          : risposta(
              {'ok': true, if (caso == 'accettato') 'duello': iniziato}));
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      if (caso == 'errore' || caso == 'risposta persa') {
        expect(find.text('Errore di prova'), findsOneWidget);
        expect(find.text('Annulla'), findsOneWidget);
        await t.pump(const Duration(seconds: 2));
        expect(letture, 2);
        await t.pump();
        expect(find.text('Ho invitato @lira'),
            caso == 'errore' ? findsOneWidget : findsNothing);
        expect(find.textContaining('ha rifiutato'), findsNothing);
      } else if (caso == 'accettato') {
        expect(find.byType(SchermataPartita), findsOneWidget);
        expect(SchermataDuello.salvato(g)?['codice'], '1234');
      } else {
        await t.pump(const Duration(seconds: 3));
        expect(letture, 1);
        expect(find.text('Ho invitato @lira'), findsNothing);
        expect(find.byType(SchermataPartita), findsNothing);
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
