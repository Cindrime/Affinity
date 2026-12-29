import 'dart:convert';

import 'package:affinity/schermate/fine.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';

import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final size in const [Size(320, 568), Size(430, 932)]) {
    for (final (vinta, xp, monete) in [
      (true, 100, 5),
      (true, 0, 0),
      (false, 0, 0)
    ]) {
      testWidgets(
          'Saldo e riepilogo $size, risolta=$vinta, premio $xp XP e $monete monete',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        var invii = 0;
        final server = MockClient((req) async {
          if (req.url.path.endsWith('/partita-esito')) {
            invii++;
            final dati = jsonDecode(req.body);
            expect(dati['risolta'], vinta);
            return http.Response(
                jsonEncode({
                  'ok': true,
                  'monete': monete,
                  'xp': xp,
                  'saldo': {'monete': 120 + monete, 'xp': xp}
                }),
                200);
          }
          return http.Response('{}', 200);
        });
        final g = await preparaGioco(t, server: server);
        g.account
          ..token = 'prova'
          ..codice = 'A'
          ..economiaAttiva = true;
        g.progressi.dopoSalvataggio = null;
        final e = g.catalogo.base.first;
        final gara = Partita(e, g.sasd);
        if (vinta) {
          gara.prova(e.parola);
        } else {
          gara.arrenditi();
        }
        final r = await t.runAsync(() => http.runWithClient(() async {
              final esiti = await Future.wait([g.fine(gara), g.fine(gara)]);
              expect(esiti.first, same(esiti.last));
              final ricevuta = await esiti.first.conferma!;
              expect(ricevuta.partita, monete);
              return esiti.first;
            }, () => server));
        expect(invii, 1);
        expect((
          g.progressi.partite,
          g.progressi.storico.length,
          g.progressi.vittorie
        ), (
          1,
          1,
          vinta ? 1 : 0
        ));
        expect((g.progressi.punti, g.progressi.monete), (xp, 120 + monete));
        await t.pumpWidget(MaterialApp(
            theme: temaAffinity,
            home: const Scaffold(body: Text('Esito di prova'))));
        mostraFineGioco(t.element(find.text('Esito di prova')), gara, g, r!);
        await t.pump();
        // La ricevuta del client HTTP vive nella zona asincrona reale.
        await t.runAsync(() => Future<void>.delayed(Duration.zero));
        await t.pump(const Duration(seconds: 1));
        await t.pump(const Duration(seconds: 1));
        expect(find.text('+100'), xp == 100 ? findsOneWidget : findsNothing);
        if (vinta) expect(find.text('${gara.punti} punti'), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 5));
      });
    }
  }
}
