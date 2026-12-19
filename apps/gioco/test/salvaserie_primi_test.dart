// Salvaserie e primi 3 minuti (13/12/2026): serie da salvare, promemoria coerente, prima partita guidata.
import 'dart:typed_data';
import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/schermate/intro.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/notifiche.dart';
import 'package:affinity/servizi/serie.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AspettoRemoto.imposta());

  StatoSerie stato(Map<String, int> giorni, String oggi, {int scudi = 0, int minima = 2}) =>
      StatoSerie.calcola(giorni: giorni, scudi: scudi, oggi: oggi, minima: minima);

  test('Stato della serie: fatta, accesa, coperta dagli scudi, interrotta ma salvabile', () {
    expect(stato({'2026-12-13': 6}, '2026-12-13').tipo, TipoSerie.fatta);
    final accesa = stato({'2026-12-12': 6}, '2026-12-13');
    expect([accesa.tipo, accesa.serie, accesa.ultimaSera], [TipoSerie.accesa, 6, true]);
    expect(stato({'2026-12-12': 6}, '2026-12-13', scudi: 1).ultimaSera, isFalse);
    final coperta = stato({'2026-12-10': 6}, '2026-12-13', scudi: 2);
    expect([coperta.tipo, coperta.saltati, coperta.ultimaSera], [TipoSerie.coperta, 2, true]);
    final rotta = stato({'2026-12-08': 9}, '2026-12-13', scudi: 1);
    expect([rotta.tipo, rotta.saltati, rotta.daRecuperare], [TipoSerie.interrotta, 4, 3]);
    // serie troppo corta, nessun Daily o oltre i 30 giorni dell'archivio: non se ne parla
    expect(stato({'2026-12-12': 1}, '2026-12-13').tipo, TipoSerie.nessuna);
    expect(stato({}, '2026-12-13').tipo, TipoSerie.nessuna);
    expect(stato({'2026-11-01': 20}, '2026-12-13').tipo, TipoSerie.nessuna);
    // chi giocava prima dell'archivio dei giorni: vale l'ultimo Daily con la serie salvata
    final vecchio = StatoSerie.calcola(giorni: const {}, ultimaDaily: '2026-12-12', serieDaily: 30, scudi: 0, oggi: '2026-12-13');
    expect([vecchio.tipo, vecchio.serie], [TipoSerie.accesa, 30]);
    // l'avviso «gioca oggi» compare dalla sera, quelli per la serie a rischio sempre
    expect(accesa.avvisoHome(10), isFalse);
    expect(accesa.avvisoHome(18), isTrue);
    expect(rotta.avvisoHome(8), isTrue);
  });

  test('Le regole del pannello admin cambiano ora dell\'avviso e serie minima', () {
    AspettoRemoto.imposta(regole: {'serie.oraAvviso': 9, 'serie.minima': 5});
    expect(SerieDaily.oraAvviso, 9);
    expect(stato({'2026-12-12': 4}, '2026-12-13', minima: SerieDaily.minima).tipo, TipoSerie.nessuna);
    expect(stato({'2026-12-12': 4}, '2026-12-13').avvisoHome(9), isTrue);
  });

  test('Il promemoria dei prossimi giorni resta vero anche se il giocatore non torna', () {
    String testo(String giorno, {int scudi = 0}) =>
        SerieDaily.testoNotifica(giorni: const {'2026-12-13': 12}, scudi: scudi, giorno: giorno);
    expect(testo('2026-12-14'), contains('si spegne a mezzanotte'));
    expect(testo('2026-12-15'), contains('puoi ancora salvarla'));
    expect(testo('2026-12-15', scudi: 1), contains('ultima occasione'));
    expect(testo('2026-12-15', scudi: 2), contains('Uno scudo protegge'));
    expect(testo('2026-12-14', scudi: 1), contains('porta la tua serie a 13'));
    // spento dal pannello: la frase di sempre
    AspettoRemoto.imposta(regole: {'serie.notifiche': false});
    expect(testo('2026-12-14'), 'Il Daily di oggi ti aspetta: una parola nuova scelta da Surrexi.');
  });

  test('Promemoria: 7 giorni a partire da domani se il Daily di oggi è fatto', () async {
    SharedPreferences.setMockInitialValues({'affinity-notifica-ora': 19});
    final p = await SharedPreferences.getInstance();
    await Notifiche.programmaSerie(p, oggi: '2026-12-13', fattoOggi: true, testo: (g) => 'T$g', adesso: DateTime(2026, 12, 13, 10));
    expect(Notifiche.ultimoProgramma.keys.first, '2026-12-14');
    expect(Notifiche.ultimoProgramma.length, 7);
    await Notifiche.programmaSerie(p, oggi: '2026-12-14', fattoOggi: false, testo: (g) => 'T$g', adesso: DateTime(2026, 12, 14, 10));
    expect(Notifiche.ultimoProgramma.keys.first, '2026-12-14');
    // senza permesso (ora spenta) non si programma nulla
    SharedPreferences.setMockInitialValues({});
    Notifiche.ultimoProgramma = const {};
    await Notifiche.programmaSerie(await SharedPreferences.getInstance(), oggi: '2026-12-13', fattoOggi: false, testo: (g) => 'x');
    expect(Notifiche.ultimoProgramma, isEmpty);
  });

  test('Un Daily dopo una serie interrotta lo dice, e recuperare i giorni la ricuce', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Progressi(await SharedPreferences.getInstance());
    p.giorniDaily = {'2026-12-09': 7, '2026-12-10': 8};
    p.ultimaDaily = '2026-12-10';
    p.serieDaily = 8;
    final e = Enigma(id: 'x', parola: 'mare', indizi: const ['acqua']);
    final partita = Partita(e, Sasd.daDati(vocabolario: 'mare', vettori: Uint8List(4)), modo: Modo.daily);
    final r = await p.registra(partita, oggiDaily: DateTime(2026, 12, 13));
    expect([r.seriePersa, r.daRecuperare, p.serieDaily], [8, 2, 1]);
    await p.recuperaDaily('2026-12-11', DateTime(2026, 12, 13));
    expect(await p.recuperaDaily('2026-12-12', DateTime(2026, 12, 13)), 11);
    expect(p.statoSerie('2026-12-13').tipo, TipoSerie.fatta);
  });

  testWidgets('Prima partita guidata: indizi chiari, aiuto da solo dopo qualche tentativo, poi le lettere', (tester) async {
    final g = await preparaGioco(tester, server: MockClient((req) async => http.Response('{}', 200)));
    AspettoRemoto.imposta(regole: {'primi.aiutoDopo': 2});
    final e = g.prossimoSolo!;
    final n = e.indizi.length;
    final lettere = e.parola.toUpperCase().split('');
    String traccia(int k) => [for (var i = 0; i < lettere.length; i++) i < k ? lettere[i] : '_'].join(' ');
    String? esito;
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: Allenamento(
        gioco: g, enigma: e, titolo: 'Prova', guidata: true, esci: () {},
        onFine: (x, _, __) => esito = x, azioni: (_) => const Text('fine'))));
    await tester.pump();
    // si parte dal penultimo indizio, il più chiaro dopo l'ultimo («Indizio 1 di 2»)
    expect(find.text(e.indizi[n - 2]), findsOneWidget);
    expect(find.text('Indizio 1 di 2'), findsOneWidget);
    Future<void> prova(String parola) async {
      final stato = tester.state(find.byType(Allenamento)) as dynamic;
      stato.parola = parola;
      stato.invia();
      await tester.pump();
      expect(stato.avviso, '', reason: parola);
    }
    await prova('acqua');
    await prova('tavolo');
    expect(find.text(e.indizi[n - 1]), findsOneWidget);
    expect(find.text('Ti do una mano: ecco un altro indizio.'), findsOneWidget);
    await prova('vino');
    await prova('piatto');
    expect(find.text(traccia(1)), findsOneWidget);
    expect(find.text('Dammi una lettera'), findsOneWidget);
    await tester.tap(find.text('Dammi una lettera'));
    await tester.pump();
    expect(find.text(traccia(2)), findsOneWidget);
    await prova(e.parola);
    expect(esito, 'vinta');
    expect(find.textContaining('Bravissimo!'), findsOneWidget);
    // Lascia terminare i tre impulsi della vittoria e verifica che l'esito resti visibile.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Bravissimo!'), findsOneWidget);
  });

  testWidgets('La regola primi.enigma sceglie l\'enigma della prima partita', (tester) async {
    final g = await preparaGioco(tester, server: MockClient((req) async => http.Response('{}', 200)));
    // build 686: il predefinito è l'enigma facilissimo (il primo di Solo era troppo difficile per cominciare)
    expect(SchermataIntro.scegliEnigma(g).id, 'intro-spiaggia');
    AspettoRemoto.imposta(regole: {'primi.enigma': 'solo'});
    expect(SchermataIntro.scegliEnigma(g).id, g.prossimoSolo!.id);
    AspettoRemoto.imposta(regole: {'primi.enigma': 'non-esiste'});
    expect(SchermataIntro.scegliEnigma(g).id, 'intro-spiaggia');
  });
}
