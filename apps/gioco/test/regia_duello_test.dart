import 'dart:async';
import 'package:affinity/schermate/partita.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'dart:convert';
import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final caso in ['vittoria', 'sconfitta', 'senza rating', 'amichevole']) {
    testWidgets('Riepilogo 1v1 compatto in Eco: $caso', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final qualita = GraficaVfx.qualita.value;
      addTearDown(() => GraficaVfx.qualita.value = qualita);
      final creato = DateTime.now().millisecondsSinceEpoch;
      const id = 'gen-90533265dc77f668c23f';
      const rivale = 'lira_della_costellazione';
      final sconfitta = caso == 'sconfitta';
      final amichevole = caso == 'amichevole';
      final base = {'codice': '3210', 'creato': creato, 'enigma': id};
      final g = await preparaGioco(t, server: MockClient((req) async =>
        http.Response(jsonEncode({'duello': {
          ...base,
          'iniziato': true,
          'vincitore': sconfitta ? rivale : 'vega',
          'io': {
            'nick': 'vega', 'best': sconfitta ? 81 : 100,
            if (caso != 'senza rating') ...{
              'ratingPrima': 1198, 'ratingDopo': sconfitta ? 1182 : 1214,
            },
          },
          'avversario': {'nick': rivale, 'best': sconfitta ? 100 : 81},
        }}), 200)));
      GraficaVfx.qualita.value = QualitaVfx.eco;
      g.account.token = 'test';
      g.account.nick = 'vega';
      g.account.ratingServer = 1198;
      await g.prefs.setString(SchermataDuello.chiaveRipresa(g), jsonEncode(base));
      await t.pumpWidget(MaterialApp(theme: temaAffinity, home:
        SchermataDuello(gioco: g, riprendi: true, amichevole: amichevole)));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(g.account.ratingServer, 1198, reason: 'Una ripresa conclusa è uno storico');
      expect(find.text('LATTUGA'), findsOneWidget);
      expect(find.text(formattaPct(81)), findsOneWidget);
      expect(find.text('+16'), caso == 'vittoria' ? findsOneWidget : findsNothing);
      expect(find.text('-16'), sconfitta ? findsOneWidget : findsNothing);
      expect(find.text('Continua').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('La mossa tardiva conserva risultato e rating confermati', (t) async {
    final mossa = Completer<http.Response>(), stato = Completer<http.Response>();
    final gara = {
      'codice': '3210', 'creato': DateTime.now().millisecondsSinceEpoch,
      'enigma': 'gen-90533265dc77f668c23f', 'iniziato': true, 'vincitore': '',
      'io': {'nick': 'vega', 'best': 0},
      'avversario': {'nick': 'lira', 'best': 0},
    };
    http.Response rispondi(Map d) => http.Response(jsonEncode({'duello': d}), 200);
    final g = await preparaGioco(t, server: MockClient((req) async {
      switch (req.url.pathSegments.last) {
        case 'duello-entra': return rispondi(gara);
        case 'duello-stato': return stato.future;
        case 'duello-mossa': return mossa.future;
        default: return http.Response('{}', 200);
      }
    }));
    g.account.token = 'test';
    g.account.nick = 'vega';
    g.account.ratingServer = 1198;
    await t.pumpWidget(MaterialApp(theme: temaAffinity, home:
      SchermataDuello(gioco: g, codiceInvito: '3210')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    final partita = t.widget<SchermataPartita>(find.byType(SchermataPartita));
    partita.onMossa!(Partita(partita.enigma, g.sasd)..prova('mare'));
    await t.pump();
    stato.complete(rispondi({...gara, 'vincitore': 'lira',
      'io': {'nick': 'vega', 'best': 23, 'ratingPrima':1198, 'ratingDopo':1182},
      'avversario': {'nick': 'lira', 'best': 100},
    }));
    await t.pump();
    expect(partita.duelloConcluso!.value, isTrue);
    mossa.complete(rispondi(gara));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('-16'), findsOneWidget);
    expect(find.text(formattaPct(23)), findsOneWidget);
    expect(g.account.ratingServer, 1182);
    await t.tap(find.text('Continua'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Rating classificata 1182'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
