import 'dart:async';
import 'dart:math' as math;

import 'package:affinity/schermate/party.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';

import 'ripasso_modalita_hub_test.dart' show apriVista;

// Il primo enigma proposto è sempre lo stesso: la serata deve scegliere
// la riserva corretta anche con un catalogo di sole due o tre parole.
class _Partita extends Fake implements Gioco {
  _Partita(List<String> parole)
      : catalogo = Catalogo([
          for (final p in parole)
            Enigma(id: p, parola: p, indizi: ['Pista $p', 'Seconda pista']),
        ]);

  @override
  final Catalogo catalogo;

  @override
  final Set<String> catalogoFermi = {};

  @override
  Enigma enigmaPerTe(
          {math.Random? rnd,
          String? tema,
          double spostamento = 0,
          String? categoria,
          String? sottocategoria}) =>
      catalogo.base.first;

  final valutate = <String>[];
  final tardiva = Completer<Affinita>();

  @override
  Future<Affinita> valutaEnigma(Enigma e, String t) async {
    valutate.add(t);
    if (t == 'tardi') return tardiva.future;
    if (t == 'fiamma') return const Affinita(95, 'fiamma');
    if (t == 'fiammaa')
      return const Affinita(95, 'fiamma', correttaDa: 'fiammaa');
    if (t == e.parola) return Affinita(100, t, esatta: true);
    return Affinita(0, t);
  }
}

Future<void> _tocca(WidgetTester t, Finder voce) async {
  if (voce.evaluate().isEmpty) {
    await t.scrollUntilVisible(voce, 150,
        scrollable: find.byType(Scrollable).first);
  }
  await t.ensureVisible(voce);
  await t.pumpAndSettle();
  await t.tap(voce);
  await t.pumpAndSettle();
}

Future<void> _inizia(WidgetTester t, _Partita g) async {
  await apriVista(t, 'it', (_) => SchermataParty(gioco: g),
      (_) async => http.Response('{}', 503));
  t.view.physicalSize = const Size(430, 932);
  await t.pumpAndSettle();
  for (final bottone in [
    'Caos',
    'Aggiungi giocatore',
    'Caos totale',
    'Gran finale',
    'Inizia la serata',
    'Via!'
  ]) {
    await _tocca(t, find.text(bottone));
  }
}

Future<String> _pronto(WidgetTester t) async {
  final vai = find.textContaining('Sono Giocatore');
  final nome = t.widget<Text>(vai).data!;
  await _tocca(t, vai);
  return nome;
}

Future<void> _scrivi(WidgetTester t, String parola) async {
  final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
  for (final c in parola.split('')) {
    tastiera.onLettera(c);
  }
  tastiera.onInvio();
  await t.pump();
  await t.pump();
}

void main() {
  testWidgets(
      'Bomba fra tre persone, una parola vale una volta anche dopo una correzione',
      (t) async {
    final g = _Partita(['candela', 'fiamma', 'luna']);
    await _inizia(t, g);
    final miccia = t.state(find.byKey(const ValueKey('m0')));
    final primo = await _pronto(t);
    await _scrivi(t, 'fiamma');
    expect(find.textContaining('fiamma'), findsNothing);
    final secondo = await _pronto(t);
    await _scrivi(t, 'FIAMMA');
    expect(find.textContaining('Parola già premiata'), findsOneWidget);
    expect(g.valutate, ['fiamma']);
    await _scrivi(t, 'fiammaa');
    expect(find.textContaining('Parola già premiata'), findsOneWidget);
    expect(find.textContaining('serve 50%'), findsOneWidget);
    await _scrivi(t, 'candela');
    expect(find.textContaining('Nuovo enigma'), findsOneWidget);
    expect(find.textContaining('candela'), findsNothing);
    final terzo = await _pronto(t);
    expect({primo, secondo, terzo}, hasLength(3));
    expect(find.textContaining('serve 65%'), findsOneWidget);
    expect(find.text('1. Pista luna'), findsOneWidget);
    expect(t.state(find.byKey(const ValueKey('m0'))), same(miccia));
    await _scrivi(t, 'fiamma');
    await _scrivi(t, 'candela');
    expect(find.textContaining('Parola già premiata'), findsOneWidget);
    expect(g.valutate, ['fiamma', 'fiammaa', 'candela']);
    await _scrivi(t, 'luna');
    expect(find.textContaining('Enigmi esauriti'), findsOneWidget);
    await _tocca(t, find.text('Classifica'));
    expect(find.text('20'), findsNWidgets(3));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Bomba ignora la risposta della miccia precedente', (t) async {
    final g = _Partita(['candela', 'luna', 'mare']);
    await _inizia(t, g);
    await _pronto(t);
    await _scrivi(t, 'tardi');
    await t.pump(const Duration(seconds: 55));
    await t.pumpAndSettle();
    expect(find.textContaining('La parola era “candela”'), findsOneWidget);
    await _tocca(t, find.text('Nuova bomba'));
    await _pronto(t);
    g.tardiva.complete(const Affinita(100, 'candela', esatta: true));
    await t.pump();
    expect(find.text('1. Pista luna'), findsOneWidget);
    expect(find.textContaining('serve 40%'), findsOneWidget);
    await _scrivi(t, 'luna');
    expect(find.textContaining('Nuovo enigma'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Bomba esaurisce un catalogo minimo senza penalità o punti doppi',
      (t) async {
    final g = _Partita(['candela', 'mare']);
    g.catalogoFermi.add('mare');
    await _inizia(t, g);
    await _pronto(t);
    await _scrivi(t, 'candela');
    expect(find.textContaining('Enigmi esauriti'), findsOneWidget);
    await _tocca(t, find.text('Classifica'));
    expect(find.text('20'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Bomba non riutilizza la soluzione svelata dopo lo scoppio',
      (t) async {
    final g = _Partita(['candela']);
    await _inizia(t, g);
    await t.pump(const Duration(seconds: 55));
    await t.pumpAndSettle();
    expect(find.textContaining('La parola era “candela”'), findsOneWidget);
    await _tocca(t, find.text('Nuova bomba'));
    expect(find.textContaining('Enigmi esauriti'), findsOneWidget);
    await _tocca(t, find.text('Classifica'));
    // Il totale e, sotto, la variazione del round.
    expect(find.text('-50'), findsNWidgets(2));
    expect(find.text('0'), findsNWidgets(2));
    await t.pumpWidget(const SizedBox());
  });
}
