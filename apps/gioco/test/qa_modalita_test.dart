// Prove delle correzioni trovate giocando a tutte le modalità come un giocatore (QA 7/12/2026).
import 'package:affinity/schermate/archivio_daily.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  test('«1 tentativi» diventa «1 tentativo» (e solo un 1 isolato)', () {
    expect(Lingua.singolari('in 1 tentativi con 1 indizi', 'it'), 'in 1 tentativo con 1 indizio');
    expect(Lingua.singolari('serie di 1 giorni, 21 tentativi, 1,5 punti', 'it'), 'serie di 1 giorno, 21 tentativi, 1,5 punti');
    expect(Lingua.singolari('Mancano 1 giocatori', 'it'), 'Manca 1 giocatore');
    expect(Lingua.singolari('found in 1 tries with 1 clues', 'en'), 'found in 1 try with 1 clue');
    expect(Lingua.singolari('in 1 Versuchen', 'de'), 'in 1 Versuch');
  });

  testWidgets('Il Daily non ripropone gli enigmi del percorso Solo', (tester) async {
    final g = await preparaGioco(tester);
    final solo = g.catalogo.solo.toSet();
    for (var d = 0; d < 120; d++) {
      final e = g.catalogo.daily(DateTime(2026, 12, 1).add(Duration(days: d)));
      expect(solo.contains(e.id), isFalse, reason: 'giorno $d: ${e.parola}');
    }
  });

  testWidgets('Esci e rientra: vince il salvataggio dell\'account, non il telefono svuotato', (tester) async {
    final g = await preparaGioco(tester);
    final p = g.progressi;
    p.monete = 599;
    p.punti = 1010;
    await p.salva();
    final salvataggio = {'quando': '2026-12-07T20:00:00Z', 'dati': {'nativa': p.toJson()}};
    // Esci: il telefono torna ospite, vuoto
    p.applica({});
    await p.salva(vuoto: true);
    expect(p.punti, 0);
    expect(p.aggiornato, 0);
    // anche se il telefono avesse una data più nuova, più esperienza vuol dire copia più avanti
    p.aggiornato = DateTime.now().millisecondsSinceEpoch + 1000;
    g.account.riprendiPerProva(salvataggio);
    expect(p.punti, 1010);
    expect(p.monete, 599);
  });

  testWidgets('Archivio Daily: a un giocatore nuovo non dice «hai saltato 30 Daily»', (tester) async {
    final g = await preparaGioco(tester);
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataArchivioDaily(gioco: g)));
    for (var i = 0; i < 20; i++) { await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50))); await tester.pump(); }
    expect(find.textContaining('Hai saltato'), findsNothing);
    expect(find.textContaining('Qui trovi i Daily'), findsOneWidget);
  });
}
