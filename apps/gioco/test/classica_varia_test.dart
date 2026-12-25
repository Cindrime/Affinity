// Classica varia (14/12/2026): Andrei «abbiamo più di 300 enigmi ma escono sempre gli stessi».
// Prima la Classica pescava solo dai 100 enigmi fissi del percorso, con un peso sulla difficoltà che
// ne faceva uscire una ventina, e finiti i nuovi ripescava anche quelli appena giocati.
// Qui si giocano molte Classiche di fila (con un giocatore che le ha già risolte quasi tutte) e si contano
// gli enigmi diversi; con l'interruttore spento tutto torna come prima.
import 'dart:math' as math;

import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

Map<String, Map<String, dynamic>> _seiLingue(String p) => {
      for (final l in ['en', 'es', 'pt', 'fr', 'de'])
        l: {'accettate': ['$p-$l'], 'indizi': ['a', 'b', 'c', 'd', 'e']},
    };

/// [n] enigmi approvati dall'admin in 6 lingue, più 10 solo italiani (in Classica sì, nei duelli online no).
List<Enigma> _approvati(int n) => [
      for (var i = 0; i < n; i++)
        Enigma(id: 'aehtra-${9000 + i}', parola: 'provavaria$i', indizi: const ['a', 'b', 'c', 'd', 'e'],
            autore: 'aehtra', portata: 'internazionale', difficolta: ['easy', 'normal', 'hard', 'expert'][i % 4], lingue: _seiLingue('provavaria$i')),
      for (var i = 0; i < 10; i++)
        Enigma(id: 'aehtra-${9500 + i}', parola: 'soloitaliano$i', indizi: const ['a', 'b', 'c'], autore: 'aehtra', portata: 'it'),
    ];

/// Gioca [partite] Classiche di fila come fa l'app (ogni enigma giocato entra nei recenti, 8 su 10 risolti).
Set<String> _gioca(Gioco g, int partite, {int seme = 7}) {
  final rnd = math.Random(seme), visti = <String>{};
  String? prima;
  for (var i = 0; i < partite; i++) {
    final e = g.enigmaDuello(rnd: rnd);
    expect(e.id, isNot(prima), reason: 'mai lo stesso enigma due volte di fila');
    prima = e.id;
    visti.add(e.id);
    g.progressi.segnaGiocato(e.id);
    if (rnd.nextDouble() < .8) g.progressi.risolti.add(e.id); // ne indovina 8 su 10
  }
  return visti;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AspettoRemoto.imposta());

  testWidgets('Classica varia: entrano gli approvati nella lingua di chi gioca, niente ripescaggi dei recenti', (tester) async {
    final g = await preparaGioco(tester);
    g.catalogo.aggiungiAehtra(_approvati(150));
    // un giocatore che ha già risolto 90 dei 100 enigmi fissi della Classica (come Andrei)
    g.progressi.risolti.addAll(g.catalogo.classica.take(90));
    g.progressi.elo = 1400;

    final pool = g.poolDuello();
    expect(pool.where((e) => e.id.startsWith('aehtra-9')).length, 160, reason: 'tutti gli approvati giocabili in italiano');
    expect(g.poolDuello(classificata: true).any((e) => e.id.startsWith('aehtra-9')), isFalse, reason: 'la Classificata resta com\'era');

    final visti = _gioca(g, 200);
    // ignore: avoid_print
    print('Classica varia: ${visti.length} enigmi diversi in 200 partite');
    expect(visti.length, greaterThanOrEqualTo(160));
  });

  testWidgets('Un enigma in 4 lingue si gioca solo in quelle; il duello usa la versione mandata dal server', (tester) async {
    final g = await preparaGioco(tester);
    addTearDown(() => Lingua.codice.value = 'it');
    Map<String, dynamic> v(String l, [String p = 'parziale']) => {'accettate': ['$p$l'], 'indizi': [for (var i = 1; i < 6; i++) '$l $i']};
    final quattro = Enigma.daJson({'id': 'aehtra-9901', 'parola': 'parzialeit', 'indizi': v('it')['indizi'], 'portata': 'internazionale',
      'lingue': {for (final l in ['it', 'es', 'fr', 'de']) l: v(l)}});
    // senza italiano: la scheda arriva scritta in inglese
    final inglese = Enigma.daJson({'id': 'aehtra-9902', 'lingua': 'en', 'parola': 'ingleseen', 'indizi': v('en')['indizi'], 'portata': 'internazionale',
      'lingue': {for (final l in ['en', 'de']) l: v(l, 'inglese')}});
    g.catalogo.aggiungiAehtra([quattro, inglese]);
    for (final (l, attesi) in [('it', ['aehtra-9901']), ('en', ['aehtra-9902']), ('de', ['aehtra-9901', 'aehtra-9902']), ('pt', <String>[])]) {
      g.catalogo.usaLingua(l);
      Lingua.codice.value = l;
      final visti = g.poolDuello().where((e) => e.id.startsWith('aehtra-99')).toList();
      expect([for (final e in visti) e.id], attesi, reason: l);
      for (final e in visti) {
        expect(e.parola, e.id == 'aehtra-9901' ? 'parziale$l' : 'inglese$l');
        expect(e.indizi.first, '$l 1');
      }
      expect(g.catalogo.liberi.where((e) => e.id.startsWith('aehtra-99')).map((e) => e.id), attesi, reason: 'stanze in $l');
    }
    final dati = {'id': 'aehtra-9901', 'parola': 'parzialept', 'indizi': v('pt')['indizi']};
    expect(g.enigmaDelDuello({'enigma': 'aehtra-9901', 'enigmaDati': dati})!.parola, 'parzialept');
    g.catalogo.usaLingua('it');
  });

  testWidgets('Anche con tutto risolto la Classica gira su tutto il pool e non ripesca i recenti', (tester) async {
    final g = await preparaGioco(tester);
    g.progressi.risolti.addAll(g.catalogo.classica);
    g.progressi.elo = 1400;
    final visti = _gioca(g, 100);
    // ignore: avoid_print
    print('Classica varia, tutto risolto: ${visti.length} enigmi diversi in 100 partite (pool ${g.poolDuello().length})');
    expect(visti.length, greaterThanOrEqualTo(60));
  });

  testWidgets('Interruttore «Classica varia» spento: solo i 100 enigmi fissi di prima', (tester) async {
    final g = await preparaGioco(tester);
    AspettoRemoto.imposta(regole: {'funzioni.classica_varia': false});
    g.catalogo.aggiungiAehtra(_approvati(150));
    expect(Gioco.classicaVaria, isFalse);
    expect(g.poolDuello().every((e) => g.catalogo.classica.contains(e.id)), isTrue);
  });
}
