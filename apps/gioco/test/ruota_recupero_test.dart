import 'dart:convert';

import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/giri_ruota.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  final premi = [for (final premio in premiRuota) premio.dai];

  testWidgets(
      'Giro pagato locale interrotto, anche due rientri pagano una volta',
      (t) async {
    final g = await preparaGioco(t);
    final giro = GiriRuota(g);
    final p = g.progressi;
    p.monete = 50;
    p.gettoni = 2;
    final r = await giro.gira(gratis: false, estrai: () => 5, premi: premi);
    expect(r.esito?.indice, 5);
    expect(giro.inAttesa, isTrue);
    for (var i = 0; i < 2; i++) {
      final salvato = Progressi(g.prefs);
      expect(salvato.monete, 0);
      expect(salvato.gettoni, 5);
      p.applica(salvato.toJson());
      expect((await GiriRuota(g).recupera(premi)).esito, r.esito);
      expect(p.gettoni, 5);
    }
    await giro.mostrato(r.esito!);
    expect(giro.inAttesa, isFalse);
  });

  testWidgets(
      'Risposta persa, verifica solo la chiave e recupera anche senza monete',
      (t) async {
    final invii = <Map<String, dynamic>>[];
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (!req.url.path.endsWith('/ruota-gira'))
        return http.Response('{}', 503);
      invii.add(jsonDecode(req.body) as Map<String, dynamic>);
      if (invii.length == 1) return http.Response('', 504);
      return http.Response(
          '{"ok":true,"duplicato":true,"indice":1,"gettoni":1,"saldo":{"monete":0}}',
          200);
    }));
    g.account
      ..token = 'test'
      ..codice = 'PRIMO'
      ..economiaAttiva = true;
    final p = g.progressi;
    p.monete = 50;
    p.gettoni = 0;
    final giro = GiriRuota(g);
    expect(
        (await giro.gira(
                gratis: false,
                estrai: () => fail('estrazione locale'),
                premi: premi))
            .esito,
        isNull);
    expect(giro.inAttesa, isTrue);
    g.account.codice = 'ALTRO';
    expect(GiriRuota(g).inAttesa, isFalse);
    g.account.codice = 'PRIMO';
    p.monete = 0;
    final recuperato = (await GiriRuota(g).recupera(premi)).esito;
    expect(recuperato?.indice, 1);
    expect(invii[1]['verificaChiave'], invii[0]['chiave']);
    expect(invii[1].containsKey('chiave'), isFalse);
    expect(p.gettoni, 1);
    expect(p.monete, 0);
    expect((await GiriRuota(g).recupera(premi)).esito?.indice, 1);
    expect(invii, hasLength(2));
    expect(Progressi(g.prefs).gettoni, 1);
    await giro.mostrato(recuperato!);
    expect(giro.inAttesa, isFalse);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Il server precedente non può avviare un altro giro in verifica',
      (t) async {
    final invii = <Map<String, dynamic>>[];
    final g = await preparaGioco(t, server: MockClient((req) async {
      invii.add(jsonDecode(req.body) as Map<String, dynamic>);
      if (invii.length == 1) return http.Response('', 504);
      if (invii.length == 2) {
        return http.Response('{"errore":"Giro senza identificativo."}', 400);
      }
      return http.Response('{"assente":true}', 200);
    }));
    g.account
      ..token = 'test'
      ..codice = 'PRIMO'
      ..economiaAttiva = true;
    final giro = GiriRuota(g);
    await giro.gira(
        gratis: true, estrai: () => fail('estrazione locale'), premi: premi);
    await giro.recupera(premi);
    expect(giro.inAttesa, isTrue);
    await giro.recupera(premi);
    expect(giro.inAttesa, isFalse);
    expect(invii, hasLength(3));
    for (final verifica in invii.skip(1)) {
      expect(verifica.containsKey('chiave'), isFalse);
      expect(verifica['verificaChiave'], invii.first['chiave']);
    }
    expect(g.progressi.ruotaGiorno, isNull);
  });

  testWidgets('Giro rifiutato, saldo aggiornato e nessun recupero in attesa',
      (t) async {
    final g = await preparaGioco(t,
        server: MockClient((req) async => http.Response(
            '{"errore":"Monete insufficienti","saldo":{"monete":20}}', 402)));
    g.account
      ..token = 'test'
      ..codice = 'PRIMO'
      ..economiaAttiva = true;
    final giro = GiriRuota(g);
    g.progressi.monete = 100;
    expect(
        (await giro.gira(
                gratis: false,
                estrai: () => fail('estrazione locale'),
                premi: premi))
            .esito,
        isNull);
    expect(g.progressi.monete, 20);
    expect(giro.inAttesa, isFalse);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Il premio è già salvato durante l’animazione e ricompare alla riapertura',
      (t) async {
    var invii = 0;
    final g = await apriVista(t, 'it', (g) {
      g.account
        ..codice = 'ID1'
        ..economiaAttiva = true;
      g.progressi.monete = 50;
      g.progressi.gettoni = 0;
      return SchermataRuota(gioco: g);
    }, (req) async {
      if (!req.url.path.endsWith('/ruota-gira'))
        return http.Response('{}', 503);
      invii++;
      return http.Response(
          '{"ok":true,"indice":5,"gettoni":3,"saldo":{"monete":0}}', 200);
    }, registrato: true);
    final paga = find.text('Costo: 50 monete');
    await t.ensureVisible(paga);
    await t.pump();
    await t.tap(paga);
    await t.pump();
    await t.pump(const Duration(milliseconds: 1));
    expect(Progressi(g.prefs).gettoni, 3);
    expect(Progressi(g.prefs).monete, 0);
    expect(GiriRuota(g).inAttesa, isTrue);
    final contesto = t.element(find.byType(SchermataRuota));
    Navigator.of(contesto).pushReplacement(PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        pageBuilder: (_, a, b) => SchermataRuota(gioco: g)));
    await t.pump();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.textContaining('HAI VINTO'), findsOneWidget);
    expect(GiriRuota(g).inAttesa, isFalse);
    expect(Progressi(g.prefs).gettoni, 3);
    expect(invii, 1);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
