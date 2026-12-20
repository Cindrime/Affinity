import 'dart:convert';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/widget/carta_daily.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';
import 'ripasso_modalita_hub_test.dart' show apriVista;

const enigma = {
  'id': 'aehtra-2',
  'parola': 'ombrello',
  'difficolta': 'normal',
  'indizi': ['uno', 'due', 'tre', 'quattro', 'cinque'],
  'forme': ['ombrello'],
};

void main() {
  const oggi = '2026-03-30', ieri = '2026-03-29';
  for (final caso in [
    'oggi',
    'ieri',
    'storico',
    'scaduto',
    'giocato',
    'id diverso'
  ]) {
    testWidgets('Invito Daily · $caso', (t) async {
      final giorno = switch (caso) {
        'ieri' => ieri,
        'scaduto' => '2026-02-01',
        _ => oggi,
      };
      final archivio = caso == 'ieri' || caso == 'storico';
      final uri = Uri.parse(caso == 'storico'
          ? 'https://cindrime.eu/daily/scheda/it/aehtra-2/1/2'
          : 'https://cindrime.eu/gioco/?daily=aehtra-2&l=it&giorno=$giorno');
      final g = await apriVista(t, 'it', (g) {
        if (caso == 'giocato') g.progressi.ultimaDaily = oggi;
        return SchermataHome(gioco: g, link: Stream.fromIterable([uri, uri]));
      }, (r) async {
        switch (r.url.path) {
          case '/api/daily':
            return http.Response(
                jsonEncode({
                  'giorno': oggi,
                  'enigma': caso == 'id diverso' || archivio
                      ? {...enigma, 'id': 'altro'}
                      : enigma,
                }),
                200);
          case '/api/daily/archivio':
            return http.Response(
                jsonEncode({
                  'oggi': oggi,
                  'giorni': [
                    {'giorno': ieri, 'enigma': enigma}
                  ],
                }),
                200);
          default:
            return http.Response('{}', 503);
        }
      });
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final partite = find.byType(SchermataPartita, skipOffstage: false);
      if (caso == 'oggi' || archivio) {
        expect(partite, findsOneWidget);
        final partita = t.widget<SchermataPartita>(partite);
        expect(partita.modo, caso == 'oggi' ? Modo.daily : Modo.classic);
        expect(partita.enigma.id, 'aehtra-2');
        expect(partita.onFine, caso == 'oggi' ? isNull : isNotNull);
      } else {
        expect(partite, findsNothing);
        final avviso = switch (caso) {
          'scaduto' => 'Questo link di sfida è scaduto.',
          'giocato' => CartaDaily.avvisoCompletamento(g.progressi.serieDaily),
          _ => 'Daily non disponibile in questo momento. Riprova tra poco.',
        };
        expect(find.text(avviso), findsOneWidget);
      }
      expect(g.percorsoBloccato, isTrue);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 8));
    });
  }
}
