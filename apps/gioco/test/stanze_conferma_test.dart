import 'dart:convert';

import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final modo in ['2v2', 'battaglia']) {
    testWidgets('$modo recupera solo la soluzione del round ancora aperto',
        (t) async {
      final invii = <Map<String, dynamic>>[];
      final stanza = <String, dynamic>{
        'modo': modo,
        'codice': '12345',
        'round': 0,
        'finito': false,
        'attesa': 0,
        'resta': 100,
        'totale': modo == '2v2' ? 3 : 5,
        'giocatori': [
          {'nick': 'uno', 'squadra': 'A', 'punti': 0, 'io': true},
          {'nick': 'due', 'squadra': 'B', 'punti': 0},
          {'nick': 'tre', 'squadra': 'A', 'punti': 0},
          {'nick': 'quattro', 'squadra': 'B', 'punti': 0},
        ],
      };
      final gioco = await apriVista(t, 'it', (g) {
        stanza['enigma'] = g.catalogo.liberi.first.id;
        return SchermataStanze(gioco: g, codiceIniziale: '12345');
      }, (r) async {
        if (r.url.path.endsWith('/stanza-mossa')) {
          invii.add(jsonDecode(r.body) as Map<String, dynamic>);
          if (invii.length == 1) return http.Response('{}', 503);
        }
        return http.Response(jsonEncode({'ok': true, 'stanza': stanza}), 200);
      }, registrato: true);
      t.view.physicalSize = const Size(420, 920);
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 1));
      final schermo = t.widget<SchermataPartita>(find.byType(SchermataPartita));
      final p = Partita(schermo.enigma, gioco.sasd)
        ..prova(schermo.enigma.parola);
      expect(p.risolta, isTrue);
      schermo.onMossa!(p);
      schermo.onFine!(p);
      await t.pump();
      expect(invii, hasLength(1));
      final resta = modo == '2v2';
      if (!resta)
        stanza.addAll({'round': 1, 'enigma': 'successivo', 'attesa': 6});
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 2));
      expect(invii, hasLength(resta ? 2 : 1));
      expect(invii.last, invii.first);
      expect(invii.last['round'], 0);
      expect(invii.last['parola'], schermo.enigma.parola);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('Vittoria per ritiro senza promessa di premio', (t) async {
    await apriVista(
        t,
        'it',
        (g) => SchermataStanze(gioco: g, prova: const {
              'modo': 'battaglia',
              'round': 0,
              'finito': true,
              'motivo': 'ritiro',
              'vince': 'uno',
              'giocatori': [
                {'nick': 'uno', 'punti': 0, 'io': true},
                {'nick': 'due', 'punti': 0, 'uscito': true},
                {'nick': 'tre', 'punti': 0, 'uscito': true},
              ],
            }),
        (_) async => http.Response('{}', 503),
        registrato: true);
    expect(
        find.text('Gli avversari hanno lasciato la partita.'), findsOneWidget);
    expect(find.textContaining('Il premio è nella Posta'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
