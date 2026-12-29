import 'dart:async';

import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/modi.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'classica_indizi_test.dart' show preparaGioco;

Future<void> _attendi(WidgetTester t, {int volte = 8}) async {
  for (var i = 0; i < volte; i++) {
    await t
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<Gioco> _prepara(WidgetTester t, {bool libera = true}) async {
  t.view.physicalSize = const Size(430, 932);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final g = await preparaGioco(t,
      server: MockClient((req) async => http.Response('{}', 200)));
  final e = g.catalogo.base.firstWhere((e) => e.parola == 'candela');
  g.progressi.risolti.add(e.id);
  g.progressi.modi['classica'] = <String, dynamic>{'serie': 2, 'record': 2};
  await t.pumpWidget(MaterialApp(
    theme: temaAffinity,
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context).push<bool>(MaterialPageRoute(
            builder: (_) => SchermataPartita(
              gioco: g,
              enigma: e,
              modo: Modo.classic,
              classica: true,
              libera: libera,
            ),
          )),
          child: const Text('Apri'),
        ),
      ),
    ),
  ));
  await t.tap(find.text('Apri'));
  await _attendi(t);
  return g;
}

Future<void> _scrivi(WidgetTester t, String parola) async {
  final k = t.widget<Tastiera>(find.byType(Tastiera));
  for (final l in parola.split('')) {
    k.onLettera(l);
  }
  await t.pump();
  k.onInvio();
  await t.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AspettoRemoto.imposta());

  test('Serie e record persistenti, una sola riscossione per giorno e soglia',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final p = Progressi(prefs);
    final m = Modi(p);
    final prima = p.monete;
    final invii = <String>[];
    p.movimentoMonete = (voce, n, rif) async {
      expect(voce, 'classica-serie');
      invii.add(rif!);
      return n;
    };
    for (var i = 1; i <= 4; i++) {
      expect(await m.registraClassica(true), (i, 0));
    }
    expect(m.prossimaSogliaClassica, 5);
    expect(await m.registraClassica(true), (5, 25));
    expect(await m.registraClassica(false), (0, 0));
    final ricaricato =
        Modi(Progressi(prefs)..movimentoMonete = p.movimentoMonete);
    expect(ricaricato.serieClassica, 0);
    expect(ricaricato.recordClassica, 5);
    expect(ricaricato.prossimaSogliaClassica, 10);
    for (var i = 1; i <= 5; i++) {
      expect(await ricaricato.registraClassica(true), (i, 0));
    }
    expect(ricaricato.p.monete, prima + 25);
    expect(invii, ['${Modi.oggi()}-5']);
    expect(ricaricato.p.punti, 0);
  });

  test('Serie con listino personalizzato, tetto, nuovo giorno e premio spento',
      () async {
    SharedPreferences.setMockInitialValues({});
    final p = Progressi(await SharedPreferences.getInstance());
    final m = Modi(p);
    final prima = p.monete;
    void configura(int n) => AspettoRemoto.imposta(regole: {
          'listino': {
            'premi': {'classica-serie': n},
          },
        });
    configura(75);
    for (var i = 1; i <= 15; i++) {
      final bonus = i == 5
          ? 75
          : i == 10
              ? 25
              : 0;
      expect(await m.registraClassica(true), (i, bonus));
    }
    expect(p.monete, prima + 100);
    expect(m.prossimaSogliaClassica, isNull);
    p.modi['classica']['giornoBonus'] = '2020-07-14';
    expect(m.prossimaSogliaClassica, 20);
    configura(0);
    expect(m.prossimaSogliaClassica, isNull);
    for (var i = 16; i <= 20; i++) {
      expect(await m.registraClassica(true), (i, 0));
    }
    expect(p.monete, prima + 100);
  });

  testWidgets('Saldo online, importo parziale o in ritardo, niente stime',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final p = Progressi(await SharedPreferences.getInstance());
    final m = Modi(p);
    final prima = p.monete;
    final lenta = Completer<int?>();
    p.movimentoMonete = (voce, n, rif) async {
      if (rif == '${Modi.oggi()}-5') return 7;
      if (rif == '${Modi.oggi()}-10') return null;
      return lenta.future;
    };
    for (var i = 1; i < 15; i++) {
      expect(await m.registraClassica(true, saldoServer: true),
          (i, i == 5 ? 7 : 0));
    }
    final attesa = m.registraClassica(true, saldoServer: true);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(await attesa, (15, 0));
    lenta.complete(12);
    await t.pump();
    expect(p.monete, prima, reason: 'il saldo lo applica solo Account');
  });

  testWidgets(
      'Ripasso vinto, la serie cresce già nel riepilogo, niente altri XP',
      (t) async {
    final g = await _prepara(t);
    final m = Modi(g.progressi);
    final prima = g.progressi.punti;
    await _scrivi(t, 'candela');
    await _attendi(t, volte: 35);
    expect(find.text('Prossimo enigma'), findsOneWidget);
    expect(g.progressi.storico.first['ripasso'], isTrue);
    expect(g.progressi.punti, prima);
    expect(m.serieClassica, 3);
    expect(m.recordClassica, 3);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Indietro a zero tentativi non propone voti e conserva la serie',
      (t) async {
    final g = await _prepara(t);
    await t.binding.handlePopRoute();
    await _attendi(t);
    expect(find.text('Prima di uscire'), findsNothing);
    expect(find.text('Apri'), findsOneWidget);
    expect(Modi(g.progressi).serieClassica, 2);
    expect(g.progressi.partite, 0);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Voto facoltativo una sola volta dopo un tentativo valido',
      (t) async {
    final g = await _prepara(t);
    await _scrivi(t, 'tamburo');
    await _attendi(t);
    await t.binding.handlePopRoute();
    await _attendi(t);
    expect(find.text('Prima di uscire'), findsOneWidget);
    await t.tap(find.text('Resta'));
    await _attendi(t);
    await t.binding.handlePopRoute();
    await _attendi(t);
    expect(find.text('Prima di uscire'), findsNothing);
    expect(find.text('Apri'), findsOneWidget);
    expect(Modi(g.progressi).serieClassica, 2);
    expect(g.progressi.votiEnigmi, isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Salta senza aver risposto conferma la resa e azzera la serie',
      (t) async {
    final g = await _prepara(t);
    await t.tap(find.text('Salta'));
    await _attendi(t);
    expect(find.text('Prima di uscire'), findsNothing);
    expect(find.byType(AlertDialog), findsOneWidget);
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Salta')));
    await _attendi(t, volte: 20);
    expect(find.text('Apri'), findsOneWidget);
    expect(Modi(g.progressi).serieClassica, 0);
    expect(Modi(g.progressi).recordClassica, 2);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Rivela senza tentativi lascia il riepilogo senza voto. Una partita fuori dalla Classica libera non interrompe la serie',
      (t) async {
    final g = await _prepara(t, libera: false);
    await t.tap(find.text('Rivela'));
    await _attendi(t);
    expect(find.byType(AlertDialog), findsOneWidget);
    await t.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Rivela')));
    await _attendi(t, volte: 35);
    expect(find.text('Prossimo enigma'), findsOneWidget);
    expect(find.text('Ti è piaciuto questo enigma?'), findsNothing);
    expect(Modi(g.progressi).serieClassica, 2);
    expect(g.progressi.votiEnigmi, isEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
