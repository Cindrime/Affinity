import 'dart:convert';

import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Pausa, ritorno immediato e recupero dopo errori consecutivi',
      (t) async {
    final transizione = t.binding.handleAppLifecycleStateChanged;
    transizione(AppLifecycleState.resumed);
    var letture = 0;
    final ciclo = CicloMultiplayer(const Duration(seconds: 2), (c) {
      letture++;
      c.risposta(letture > 2);
    });
    addTearDown(() {
      ciclo.cancel();
      transizione(AppLifecycleState.resumed);
    });
    await t.pump(const Duration(seconds: 4));
    expect(letture, 2);
    await t.pump(const Duration(seconds: 3));
    expect(letture, 2);
    await t.pump(const Duration(seconds: 1));
    expect(letture, 3);
    await t.pump(const Duration(seconds: 2));
    expect(letture, 4);
    transizione(AppLifecycleState.inactive);
    transizione(AppLifecycleState.paused);
    await t.pump(const Duration(minutes: 5));
    expect(letture, 4);
    transizione(AppLifecycleState.resumed);
    expect(letture, 5);
    await t.pump(const Duration(seconds: 2));
    expect(letture, 6);
    transizione(AppLifecycleState.inactive);
    ciclo.cancel();
    transizione(AppLifecycleState.resumed);
    await t.pump(const Duration(seconds: 10));
    expect(letture, 6);
  });

  testWidgets(
      'Invito in pausa, una lettura al ritorno senza raffica di recupero',
      (t) async {
    var letture = 0;
    final transizione = t.binding.handleAppLifecycleStateChanged;
    addTearDown(() => transizione(AppLifecycleState.resumed));
    await apriVista(t, 'it', (g) => SchermataDuello(gioco: g, invita: 'vega'),
        (r) async {
      if (r.url.path.endsWith('/duello-stato')) letture++;
      return http.Response(
          jsonEncode({
            'duello': {
              'codice': '1234',
              'invitato': 'vega',
              'iniziato': false,
              'io': {'nick': 'lira', 'best': 0},
            }
          }),
          200);
    }, registrato: true);
    await t.pump(const Duration(seconds: 2));
    expect(letture, 1);
    transizione(AppLifecycleState.inactive);
    await t.pump(const Duration(seconds: 20));
    expect(letture, 1);
    transizione(AppLifecycleState.resumed);
    await t.pump();
    expect(letture, 2);
    await t.pump(const Duration(milliseconds: 1900));
    expect(letture, 2);
    await t.pump(const Duration(milliseconds: 100));
    expect(letture, 3);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  for (final modo in ['2v2', 'battaglia']) {
    testWidgets('$modo aggiorna la barra solo con novità visibili', (t) async {
      final rivale = {'nick': 'due', 'squadra': 'B', 'punti': 0, 'best': 0};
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
          rivale,
          {'nick': 'tre', 'squadra': 'A', 'punti': 0},
          {'nick': 'quattro', 'squadra': 'B', 'punti': 0},
        ]
      };
      var letture = 0;
      await apriVista(t, 'it', (g) {
        stanza['enigma'] = g.catalogo.liberi.first.id;
        return SchermataStanze(gioco: g, codiceIniziale: '12345');
      }, (r) async {
        if (r.url.path.endsWith('/stanza-stato')) letture++;
        return http.Response(jsonEncode({'ok': true, 'stanza': stanza}), 200);
      }, registrato: true);
      t.view.physicalSize = const Size(420, 920);
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 1));
      BarraStanza barra() => t.widget<BarraStanza>(find.byType(BarraStanza));
      final prima = barra().stanza;
      final iniziali = letture;
      for (var i = 1; i <= 5; i++) {
        stanza['resta'] = 100 - 2 * i;
        await t.pump(const Duration(seconds: 2));
        expect(barra().stanza, same(prima));
      }
      expect(letture, iniziali + 5);
      rivale['best'] = 65;
      await t.pump(const Duration(seconds: 2));
      expect(barra().stanza['giocatori'][1]['best'], 65);
      stanza['resta'] = 10;
      await t.pump(const Duration(seconds: 2));
      expect(barra().stanza['resta'], 10);
      // Se il server corregge il tempo, sparisce anche la traccia urgente.
      stanza['resta'] = 12;
      await t.pump(const Duration(seconds: 2));
      expect(barra().stanza['resta'], 12);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
