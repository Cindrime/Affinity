import 'dart:convert';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final guerra in [false, true]) {
    testWidgets(
        'Enigma del club assente in locale, lingua tedesca, guerra $guerra',
        (t) async {
      const id = 'fuori-catalogo';
      final club = {
        'nome': 'Astro',
        'sigla': 'AS',
        'ruolo': 'membro',
        'livello': 1,
        'xp': 0,
        'xpProssimo': 4,
        'lega': 0,
        'posizione': 1,
        'cassa': 0,
        'punti': 0,
        'obiettivo': 100,
        'membri': [],
        'missioni': [],
        'giorni': {},
        'stelle': [],
        if (guerra)
          'guerra': {
            'id': 'gara1',
            'noi': 0,
            'loro': 0,
            'fine': DateTime.now()
                .add(const Duration(days: 1))
                .millisecondsSinceEpoch,
            'avversario': 'Sole',
            'fatti': [],
            'enigmi': [id, 'b', 'c']
          }
        else
          'enigma': {'id': id, 'giorno': '2026-12-10'},
      };
      final corpi = <Map<String, dynamic>>[];
      final g =
          await apriVista(t, 'de', (g) => SchermataClub(gioco: g), (req) async {
        final rotta = req.url.pathSegments.last;
        if (!rotta.startsWith('club')) return http.Response('{}', 503);
        if (rotta != 'club')
          corpi.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response.bytes(
            utf8.encode(jsonEncode({
              'ok': true,
              'club': club,
              'classifica': [],
              if (rotta != 'club')
                'scheda': {
                  'id': id,
                  'lingua': 'de',
                  'parola': 'kerze',
                  'indizi': ['Erste Spur', 'Zwei', 'Drei', 'Vier', 'Fünf'],
                  'forme': ['kerze', 'kerzen'],
                  'lingue': {
                    'it': {
                      'accettate': ['candela']
                    }
                  }
                }
            })),
            200);
      }, registrato: true);
      await g.prefs.setInt(
          'affinity-percorso-${g.account.codice}-solo', g.catalogo.solo.length);
      expect(g.percorsoBloccato, isFalse);
      expect(g.catalogo.perId(id), isNull);
      if (guerra) {
        final tab = find.text(tr('Attività'));
        await t.scrollUntilVisible(tab, 100,
            scrollable: find.byType(Scrollable).first);
        await t.pumpAndSettle();
        await t.tap(tab);
        await t.pumpAndSettle();
      }
      final azione = find.text(guerra
          ? tr('Enigma {i} della guerra', {'i': 1})
          : tr('Gioca l’enigma'));
      await t.scrollUntilVisible(azione, 100,
          scrollable: find.byType(Scrollable).last);
      await t.pumpAndSettle();
      await t.tap(azione.hitTestable());
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final pagina = find.byType(SchermataPartita);
      final partita = t.widget<SchermataPartita>(pagina);
      expect(partita.enigma.id, id);
      expect(partita.enigma.lingua, 'de');
      expect(partita.enigma.parola, 'kerze');
      expect(partita.enigma.parolaItaliana, 'candela');
      expect(partita.enigma.indizi.first, 'Erste Spur');
      expect(corpi.single['lingua'], 'de');
      if (!guerra) expect(corpi.single['apri'], true);
      partita.onFine!(Partita(partita.enigma, g.sasd)..prova('kerze'));
      Navigator.of(t.element(pagina)).pop();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(corpi.last['id'], id);
      expect(corpi.last['risolta'], true);
      expect(corpi.last['parola'], 'kerze');
      if (guerra) {
        expect(corpi.last['guerra'], 'gara1');
        expect(corpi.last['indice'], 0);
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
