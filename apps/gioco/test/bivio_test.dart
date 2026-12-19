import 'dart:math';
import 'package:affinity/schermate/bivio.dart';
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/servizi/bivio.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  test('Ogni bivio ha tre risposte distinguibili in ogni lingua', () {
    for (final (l, _) in Lingua.supportate.indexed) {
      for (final tema in temiBivio) {
        expect(tema.apertura[l].trim(), isNotEmpty);
        expect(tema.voci.length, 3);
        for (int a = 0; a < 3; a++) {
          for (int b = a + 1; b < 3; b++) {
            // Due piste bastano sempre per distinguere le tre parole.
            expect(tema.voci.map((v) => (v.piste[a][l], v.piste[b][l])).toSet(),
                hasLength(3));
          }
          for (final v in tema.voci) {
            final quante =
                tema.voci.where((x) => x.piste[a][l] == v.piste[a][l]).length;
            expect(quante,
                tema.voci.where((x) => x.piste[a][0] == v.piste[a][0]).length);
          }
        }
        expect(tema.voci.map((v) => v.parola[l]).toSet(), hasLength(3));
        expect(tema.voci.map((v) => v.piste.map((p) => p[l]).join('|')).toSet(),
            hasLength(3));
        for (final v in tema.voci) {
          expect(v.piste.length, 3);
          expect(v.parola[l].trim(), isNotEmpty);
          for (final p in v.piste) {
            expect(p[l].trim(), isNotEmpty);
            expect(
                p[l].toLowerCase(), isNot(contains(v.parola[l].toLowerCase())));
          }
        }
      }
    }
  });

  test('Piste extra e risposte doppie, tre temi distinti e replay', () {
    final caso = Random(72);
    for (int n = 0; n < 30; n++) {
      final m = ManoBivio(caso: caso);
      final temi = <TemaBivio>{};
      for (int t = 0; t < 3; t++) {
        expect(temi.add(m.tema), isTrue);
        expect(m.avanti(), isFalse);
        expect(m.rispondi(1), isFalse);
        expect(m.numero, t + 1);
        expect(m.soluzione(0), isNull);
        expect(m.apri(5), isFalse);
        for (int i = 0; i <= t; i++) {
          expect(m.apri(i), isTrue);
          expect(m.apri(i), isFalse);
          expect(m.valore, 3 - i);
        }
        final target = m.tema.voci.singleWhere((v) => [
              for (int i = 0; i < 3; i++) v.piste[i][0] == m.indizio(i, 0)
            ].every((v) => v));
        final scelta = [for (int i = 0; i < 3; i++) m.parola(i, 0)]
            .indexOf(target.parola[0]);
        expect(m.rispondi(scelta), isTrue);
        expect(m.indovinata, isTrue);
        expect(m.soluzione(0), target.parola[0]);
        expect(m.rispondi(scelta), isFalse);
        expect(m.apri(2), isFalse);
        expect(m.avanti(), t != 2);
      }
      expect(m.finita, isTrue);
      expect(m.punti, 6);
      final altra = ManoBivio(caso: caso, evita: m.tema);
      expect(altra.tema, isNot(m.tema));
      expect(altra.punti, 0);
      altra.apri(1);
      final errata = [for (int i = 0; i < 3; i++) i].firstWhere((i) => altra
          .tema.voci
          .singleWhere((v) => v.parola[0] == altra.parola(i, 0))
          .piste
          .any((p) =>
              !List.generate(3, (j) => altra.indizio(j, 0)).contains(p[0])));
      expect(altra.rispondi(errata), isTrue);
      expect(altra.indovinata, isFalse);
      expect(altra.punti, 0);
    }
  });

  testWidgets('Interruttore spento, invito assente', (t) async {
    addTearDown(() => AspettoRemoto.imposta());
    AspettoRemoto.imposta(regole: {'funzioni.bivio': false});
    await apriVista(t, 'it', (g) => SchermataMinigiochi(gioco: g),
        (_) async => http.Response('{}', 503));
    await t.drag(find.byType(ListView), const Offset(0, -1500));
    await t.pumpAndSettle();
    expect(find.byType(InvitoBivio), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  for (final lingua in ['it', 'de']) {
    testWidgets('Dal catalogo ad una mano completa su schermo stretto, $lingua',
        (t) async {
      final g = await apriVista(t, lingua, (g) => SchermataMinigiochi(gioco: g),
          (_) async => http.Response('{}', 503));
      final saldo = g.progressi.monete;
      await t.scrollUntilVisible(find.byType(InvitoBivio), 140);
      await t.pumpAndSettle();
      await t.tap(find.byType(InvitoBivio));
      await t.pumpAndSettle();
      expect(find.byType(SchermataBivio), findsOneWidget);
      Future<void> premi(String key) async {
        final f = find.byKey(ValueKey('bivio-$key'));
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      final risposta = find.byKey(const ValueKey('bivio-parola-0'));
      for (int i = 0; i < 3; i++) {
        expect(t.widget<OutlinedButton>(risposta).onPressed, isNull);
        await premi('pista-0');
        expect(t.widget<OutlinedButton>(risposta).onPressed, isNotNull);
        await premi('pista-2');
        await premi('parola-0');
        expect(risposta, findsNothing);
        if (i == 2) expect(find.text(tr('Ancora')), findsOneWidget);
        await premi('avanti');
      }
      expect(find.text('1 / 3'), findsOneWidget);
      expect(g.progressi.monete, saldo);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
