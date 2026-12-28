import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/modi.dart';
import 'package:affinity/servizi/segnalibro_storie.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:affinity/widget/traguardo_vittoria.dart';
import 'package:affinity/widget/vittorie_astrali.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';

import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  test('La serie comunica la prossima soglia oppure il premio confermato', () {
    TraguardoVittoria serie(int n, int record, {int? soglia, int bonus = 0}) =>
        traguardoVittoria(
          astrali: true,
          impresa: Impresa.cometa,
          premio: false,
          sogliaBonus: soglia,
          serie: (vittorie: n, recordPrima: record, bonus: bonus),
        );
    expect(serie(3, 10, soglia: 5).riga, 'Serie 3 · bonus a 5');
    expect(serie(4, 4, soglia: 5).riga, 'Serie 4 · ancora una per il record');
    expect(serie(5, 4, bonus: 25), (
      riga: 'Serie record · 5 · +25 monete',
      gesto: Impresa.record,
      accento: 'raro',
    ));
    expect(serie(5, 7).riga, 'Serie 5');
    expect(serie(6, 9, soglia: 5).riga, 'Serie 6');
  });

  test('Stelle per il forziere e prima chiusura del mondo sono distinte', () {
    TraguardoVittoria mondo(int mancanti, {bool completa = false}) =>
        traguardoVittoria(
          astrali: true,
          impresa: Impresa.cometa,
          premio: true,
          mondo: (
            completato: completa,
            apreBoss: completa,
            stelle: mancanti < 0 ? 30 : 30 - mancanti,
            mancanti: mancanti,
          ),
        );
    expect(mondo(1).riga, 'Manca una stella al forziere');
    expect(mondo(3).riga, 'Altre 3 stelle per il forziere');
    expect(mondo(0).riga, 'Forziere pronto');
    expect(mondo(-1).riga, 'Al primo colpo');
    expect(mondo(7, completa: true), (
      riga: 'Mondo completo · boss sbloccato',
      gesto: Impresa.mondo,
      accento: 'grado',
    ));
    expect(mondo(0, completa: true).riga, 'Mondo completo · forziere pronto');
  });

  test('Ultimo secondo con un solo accento e spegnimento da interruttore', () {
    for (final attivo in [true, false]) {
      final traguardo = traguardoVittoria(
        astrali: attivo,
        impresa: Impresa.ultimoSecondo,
        premio: true,
      );
      expect(traguardo.gesto, attivo ? Impresa.ultimoSecondo : null);
      expect(traguardo.accento, attivo ? 'scia_6' : 'costellazione');
      expect(traguardo.riga, attivo ? 'All’ultimo secondo!' : null);
    }
  });

  test('Solo la squadra vincente ancora in gioco celebra una rimonta', () {
    final s = {
      'finito': true,
      'modo': '2v2',
      'vince': 'A',
      'totale': 3,
      'giocatori': [
        {'io': true, 'squadra': 'A'}
      ],
      'esiti': [
        {'round': 0, 'vince': 'B'},
        {'round': 1, 'vince': 'A'},
        {'round': 2, 'vince': 'A'},
      ],
    };
    expect(rimontaStanza(s), isTrue);
    for (final eccezione in [
      {'finito': false},
      {'totale': 4},
      {'motivo': 'ritiro'},
      {'variante': 'intesa'},
      {'vince': 'B'},
      {
        'giocatori': [
          {'io': true, 'squadra': 'A', 'uscito': true}
        ]
      },
    ]) {
      expect(rimontaStanza({...s, ...eccezione}), isFalse);
    }
    AspettoRemoto.imposta(regole: {'funzioni.vittorie_astrali': false});
    addTearDown(() => AspettoRemoto.imposta());
    expect(rimontaStanza(s), isFalse);
  });

  for (final ridotto in [true, false]) {
    testWidgets(
        'Riepilogo compatto, un solo gesto e nessun record fra lingue, movimento ridotto $ridotto',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final g = await preparaGioco(tester);
      final e = g.catalogo.base.first;
      final p = Partita(e, g.sasd)..prova(e.parola);
      expect(p.risolta, isTrue);
      final ora = {
        'id': e.id,
        'm': p.modo.name,
        'r': true,
        's': 5,
        'l': e.lingua
      };
      final prima = {...ora, 's': 8};
      expect(impresaDi(p, [ora, prima]), Impresa.record);
      expect(
          impresaDi(p, [
            ora,
            {...prima, 'l': 'altra'}
          ]),
          Impresa.cometa);
      expect(
          impresaDi(p, [
            ora,
            {...prima, 'libera': true}
          ]),
          Impresa.cometa);
      await tester.pumpWidget(MaterialApp(
        theme: temaAffinity,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: ridotto),
          child: child!,
        ),
        home: Builder(
            builder: (context) => TextButton(
                  onPressed: () => mostraFineGioco(
                      context, p, g, const Ricompensa(), mondo: (
                    completato: true,
                    apreBoss: true,
                    stelle: 28,
                    mancanti: 2
                  )),
                  child: const Text('Apri'),
                )),
      ));
      await tester.tap(find.text('Apri'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 650));
      expect(find.text('Mondo completo · boss sbloccato'), findsOneWidget);
      expect(tester.widget<GestoVittoria>(find.byType(GestoVittoria)).tipo,
          Impresa.mondo);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Prossimo enigma'));
      await tester.pumpAndSettle();
      expect(find.text('Apri'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 2));
    });
  }

  testWidgets(
      'Avventura · dal segnalibro alla decima tappa, 30 stelle e forziere pronto',
      (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = await preparaGioco(t,
        server: MockClient((req) async => http.Response('{}', 200)));
    final m = mondiAvventura(g)
        .firstWhere((m) => RegExp(r'^[a-z]+$').hasMatch(m.livelli.last.parola));
    final archivio = Modi(g.progressi);
    archivio.ricordaMondi({m.tema: m.tappe}, {m.tema});
    for (final id in m.tappe.take(9)) {
      g.progressi.avventura[id] = 3;
    }
    await SegnalibroStorie.scrivi(
        g, 'mondo', {'tema': m.tema, 'enigma': m.tappe.last});
    await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: SchermataAvventura(gioco: g, riprendi: true)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(t.widget<SchermataPartita>(find.byType(SchermataPartita)).enigma.id,
        m.livelli.last.id);
    final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
    for (final lettera in m.livelli.last.parola.split('')) {
      tastiera.onLettera(lettera);
    }
    await t.pump();
    tastiera.onInvio();
    for (var i = 0; i < 35; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(g.progressi.avventura[m.tappe.last], 3);
    expect(find.text('Mondo completo · forziere pronto'), findsOneWidget);
    expect(t.widget<GestoVittoria>(find.byType(GestoVittoria)).tipo,
        Impresa.mondo);
    expect(archivio.forzieriAperti, isNot(contains(m.tema)));
    await t.tap(find.text('Percorso'));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Tocca per aprirlo!'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
