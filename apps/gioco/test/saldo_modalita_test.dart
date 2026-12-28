import 'dart:async';

import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/modi.dart';
import 'package:affinity/tema.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets(
      'Due giorni da 20 minigiochi, tetto e premi parziali senza perdita del record',
      (t) async {
    final g = await preparaGioco(t,
        server: MockClient((_) async => http.Response('{}', 503)));
    g.account.token = 'test';
    g.account.economiaAttiva = true;
    final p = g.progressi, saldo = p.monete;
    var pagati = 0, richiesti = 0, invii = 0;
    p.movimentoMonete = (voce, monete, rif) async {
      expect(voce, 'minigioco');
      invii++;
      richiesti += monete;
      final n = monete.clamp(0, 300 - pagati);
      pagati += n;
      p.monete += n;
      return n;
    };
    for (var giorno = 0; giorno < 2; giorno++) {
      pagati = 0;
      var parziali = 0;
      for (var partita = 0; partita < 20; partita++) {
        final tipo =
            ['intruso', 'ponte', 'svela', 'ordina', 'catena'][partita % 5];
        final punti = partita == 0 ? 50 : 600 + partita;
        final precedente = p.recordMini[tipo] ?? 0;
        final saldoPrima = p.monete;
        final esito = await concludiMini(g, tipo, punti);
        final pagato = p.monete - saldoPrima;
        expect(esito.record, punti > precedente);
        expect(p.recordMini[tipo], punti > precedente ? punti : precedente);
        expect(esito.premio.confermato, pagato);
        expect(p.monete, saldo + giorno * 300 + pagati);
        if (pagato == 0) {
          expect(esito.premio.testo(), 'Nessuna moneta accreditata');
        } else if (pagato < esito.premio.previsto) {
          parziali++;
          expect(esito.premio.testo(suffisso: ' ×2'), '+$pagato monete');
        }
      }
      expect(parziali, 1);
      expect(pagati, 300);
    }
    expect(invii, 40);
    expect(richiesti, greaterThan(600));
    expect(p.monete, saldo + 600);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Infinito, il contatore segue il pagamento anche con tetto condiviso',
      (t) async {
    final g = await preparaGioco(t,
        server: MockClient((_) async => http.Response('{}', 503)));
    g.account.token = 'test';
    g.account.economiaAttiva = true;
    final p = g.progressi, saldo = p.monete, m = Modi(p);
    var disponibili = 13;
    p.movimentoMonete = (voce, monete, rif) async {
      expect(voce, 'infinito');
      expect(monete, 5);
      final pagato = monete.clamp(0, disponibili);
      disponibili -= pagato;
      p.monete += pagato;
      return pagato;
    };
    for (var i = 0; i < 12; i++) {
      final n = await m.premiaInfinito(saldoServer: true);
      expect(
          n,
          i < 2
              ? 5
              : i == 2
                  ? 3
                  : 0);
      expect(m.premiInfinitoOggi, p.monete - saldo);
    }
    expect(m.premiInfinitoOggi, 13);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Lampo, vittoria e resa alla soglia del tetto, i punti restano separati dalle monete',
      (t) async {
    final g = await preparaGioco(t,
        server: MockClient((_) async => http.Response('{}', 503)));
    g.account.token = 'test';
    g.account.economiaAttiva = true;
    final saldo = g.progressi.monete;
    final importi = <int>[];
    g.progressi.movimentoMonete = (voce, n, rif) async {
      expect(voce, 'lampo');
      importi.add(n);
      final pagato = importi.length == 1 ? 2 : 0;
      g.progressi.monete += pagato;
      return pagato;
    };
    await t.pumpWidget(MaterialApp(
        theme: temaAffinity, home: const Scaffold(body: Text('Partenza'))));
    final fine = giocaLampo(t.element(find.text('Partenza')), g);
    for (final vinta in [true, true, false, true, false]) {
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      final pagina = t.widget<SchermataPartita>(find.byType(SchermataPartita));
      final p = Partita(pagina.enigma, g.sasd, modo: Modo.classic);
      if (vinta) {
        p.prova(pagina.enigma.parola);
      } else {
        p.arrenditi();
      }
      pagina.onFine!(p);
      pagina.onFine!(p);
      Navigator.of(t.element(find.byType(SchermataPartita))).pop(true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(importi, [30, 32, 30]);
    expect(g.progressi.monete, saldo + 2);
    expect(Modi(g.progressi).recordLampo, 122);
    expect(find.text('Bonus Lampo per velocità e serie: +2 monete'),
        findsOneWidget);
    Navigator.of(t.element(find.byType(AlertDialog))).pop(false);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await fine;
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  for (final ricevuta in <int?>[0, 3, null]) {
    testWidgets('Svela, premio nominale e ricevuta server $ricevuta',
        (t) async {
      t.view.physicalSize = const Size(430, 932);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final g = await preparaGioco(t,
          server: MockClient((_) async => http.Response('{}', 503)));
      g.account.token = 'test';
      g.account.economiaAttiva = true;
      final p = g.progressi, saldo = p.monete;
      final conferma = Completer<int?>();
      final invii = <int>[];
      p.movimentoMonete = (voce, monete, rif) async {
        expect(voce, 'minigioco');
        invii.add(monete);
        final pagato = await conferma.future;
        if (pagato != null) p.monete = saldo + pagato;
        return pagato;
      };
      await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: SchermataSvela(gioco: g),
      ));
      await t.pump(const Duration(milliseconds: 500));
      for (var i = 1; i <= 5; i++) {
        final immagini = t
            .widgetList<Image>(find.byType(Image))
            .map((w) => w.image)
            .whereType<AssetImage>()
            .map((a) => a.assetName);
        final parola = immaginiSvela.entries
            .singleWhere((e) => immagini.contains(e.value))
            .key;
        final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
        parola.split('').forEach(tastiera.onLettera);
        tastiera.onInvio();
        await t.pump();
        if (i < 5) {
          await t.tap(find.text('Prossima immagine'));
          await t.pump();
        }
      }
      await t.tap(find.text('Fine'));
      await t.pump();
      final premio = moneteMinigioco('svela', p.recordMini['svela']!);
      expect(premio, greaterThan(3));
      expect(invii, [premio]);
      expect(p.monete, saldo, reason: 'Una stima non è spendibile.');
      if (ricevuta != null) conferma.complete(ricevuta);
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(AlertDialog), findsOneWidget);
      if (ricevuta == 0) {
        expect(find.text('Nessuna moneta accreditata'), findsOneWidget);
      } else if (ricevuta == null) {
        expect(find.textContaining('Stima'), findsOneWidget);
        conferma.complete(2);
        await t.pump();
      } else {
        expect(find.text('+3 monete'), findsOneWidget);
      }
      expect(p.monete, saldo + (ricevuta ?? 2));
      expect(invii, [premio]);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  }
}
