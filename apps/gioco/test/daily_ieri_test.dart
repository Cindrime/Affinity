import 'dart:convert';
import 'package:affinity/schermate/archivio_daily.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/daily_ieri.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;
import 'ripasso_modalita_hub_test.dart' show apriVista;

Map<String, dynamic> rapporto(Enigma e) => {
      'disponibile': true,
      'giorno': '2026-03-29',
      'lingua': 'it',
      'enigma': e.id,
      'parola': e.parola,
      'totale': 100,
      'primoColpo': 9,
      'piste': [
        {'parola': 'luna', 'percentuale': 36},
        {'parola': 'sole', 'percentuale': 23}
      ]
    };

void main() {
  testWidgets(
      'Piste del catalogo solo per account, senza testo libero, ripetizioni o soluzione',
      (t) async {
    final invii = <Map>[];
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (req.url.path == '/api/daily/esito') invii.add(jsonDecode(req.body));
      return http.Response('{}', 200);
    }));
    final e = g.catalogo.base.first;
    final seconda = g.catalogo.base[1].parola;
    final p = Partita(e, g.sasd, modo: Modo.daily)
      ..tentativi.addAll([
        Tentativo(seconda, 30, 1),
        const Tentativo('un_nome_privato', 0, 2),
        Tentativo(seconda, 30, 3)
      ]);
    p.prova(e.parola);
    expect(p.risolta, isTrue);
    await g.esitoDaily(p);
    expect(invii.single.containsKey('piste'), isFalse);
    g.account.token = 'test';
    await g.esitoDaily(p);
    expect(invii.last['piste'], [seconda]);
    expect(invii.last['lingua'], 'it');
    await ricordaPiste(g.prefs, '2026-03-29', p, g.catalogo);
    await ricordaPiste(g.prefs, '2026-03-30', p, g.catalogo);
    expect(pisteSulTelefono(g.prefs, '2026-03-29', 'it', e.id), {seconda});
    expect(pisteSulTelefono(g.prefs, '2026-03-29', 'fr', e.id), isEmpty);
    AspettoRemoto.imposta(regole: {'funzioni.daily_ieri': false});
    addTearDown(() => AspettoRemoto.imposta());
    await g.esitoDaily(p);
    expect(invii.last.containsKey('piste'), isFalse);
  });
  test('Rifiuta un’altra edizione, dati parziali o un gruppo troppo piccolo',
      () {
    const e = Enigma(
        id: 'x', parola: 'stella', forme: ['stella'], indizi: ['Brillo']);
    final dato = rapporto(e);
    for (final errore in [
      {'lingua': 'en'},
      {'enigma': 'y'},
      {'parola': 'luna'},
      {'giorno': '2026-03-30'},
      {'disponibile': false},
      {'totale': 19},
      {'piste': [], 'primoColpo': null}
    ]) {
      expect(RisultatoIeri.leggi({...dato, ...errore}, '2026-03-29', 'it', e),
          isNull,
          reason: '$errore');
    }
    expect(
        RisultatoIeri.leggi(dato, '2026-03-29', 'it', e)!
            .piste
            .first
            .percentuale,
        36);
  });
  for (final giocato in [false, true]) {
    testWidgets('Ieri in Archivio, nessuna anticipazione, giocato $giocato',
        (t) async {
      late Enigma e;
      var richieste = 0;
      await apriVista(t, 'it', (g) {
        e = g.catalogo.daily(DateTime(2026, 3, 29));
        if (giocato) g.progressi.giorniDaily['2026-03-29'] = 1;
        return SchermataArchivioDaily(gioco: g);
      }, (req) async {
        if (req.url.path == '/api/daily/archivio')
          return http.Response('{"oggi":"2026-03-30","giorni":[]}', 200);
        if (req.url.path == '/api/daily/ieri') {
          richieste++;
          if (richieste == 1) return http.Response('{}', 503);
          return http.Response.bytes(utf8.encode(jsonEncode(rapporto(e))), 200);
        }
        return http.Response('{}', 503);
      });
      await t.pumpAndSettle();
      expect(richieste, giocato ? 1 : 0);
      if (giocato) {
        await t.ensureVisible(find.text('Ricarica le statistiche di ieri'));
        await t.pumpAndSettle();
        await t.tap(find.text('Ricarica le statistiche di ieri'));
        await t.pumpAndSettle();
        expect(find.text('36%'), findsOneWidget);
        expect(find.text('Il 9% ha indovinato al primo tentativo.'),
            findsOneWidget);
      }
      expect(find.text(e.parola.toUpperCase()),
          giocato ? findsOneWidget : findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 6));
    });
  }
}
