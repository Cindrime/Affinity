import 'package:affinity/schermate/detective.dart';
import 'package:affinity/servizi/creazioni.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/segnalibro_storie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

const _prova = 'Impronte sul davanzale.';
const _richiamo = 'La porta era chiusa a chiave.';
const _nascosto = 'Nessuno era passato dalla scala.';
const _finale = 'Solo la custode aveva la seconda chiave.';
const _epilogo = 'La custode ha restituito il quadro.';
const _capitoli = [
  CapitoloCaso('Un vetro in frantumi.', null, '', [
    IndizioGiallo(_prova, false),
  ]),
  CapitoloCaso(_richiamo, null, '', [
    IndizioGiallo('Una chiave era sparita.', true),
  ]),
  CapitoloCaso(_nascosto, null, '', [
    IndizioGiallo('La serratura era intatta.', true),
  ]),
];
const _persone = [
  Sospettato('Ada', 'custode'),
  Sospettato('Leo', 'postino'),
  Sospettato('Eva', 'pittrice'),
];

Future<Gioco> _riapri(WidgetTester t, Caso caso,
    {String fase = 'accusa', int capitolo = 2}) async {
  return apriVista(t, 'it', (g) {
    SegnalibroStorie.scrivi(g, 'indagine', {
      'caso': caso.toJson(),
      'fase': fase,
      'capitolo': capitolo,
      'trovata': true,
      'scelte': {
        '0-0': true,
        '1-0': false,
        if (capitolo == 2) '2-0': false,
      },
      'scartati': ['Leo'],
      'tentativi': [],
      'aiutato': [],
      'moventi': [],
    });
    return SchermataDetective(gioco: g);
  }, (_) async => http.Response('{}', 404));
}

Future<void> _vedi(WidgetTester t, String titolo) async {
  final f = find.text(titolo);
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(f, 140,
        scrollable: find.byType(Scrollable).first);
  }
  await t.ensureVisible(f);
  await t.pump();
  expect(f, findsOneWidget);
}

Future<void> _premi(WidgetTester t, String titolo) async {
  await _vedi(t, titolo);
  await t.tap(find.text(titolo));
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  const caso = Caso('Il quadro', 'Una tela sparita.', _capitoli,
      sospettati: _persone,
      colpevole: 'Ada',
      indizioFinale: _finale,
      epilogo: _epilogo);

  testWidgets('Ripresa senza anticipare prove, verdetto o capitoli successivi',
      (t) async {
    await _riapri(t, caso, fase: 'lettura', capitolo: 1);
    expect(find.text(tr('Dove eravamo')), findsOneWidget);
    expect(find.text(_richiamo), findsWidgets);
    expect(find.text(_prova), findsOneWidget);
    expect(find.text('Hai escluso Leo'), findsOneWidget);
    expect(find.text(_nascosto), findsNothing);
    expect(find.text(_finale), findsNothing);
    expect(find.text(_epilogo), findsNothing);
    expect(find.text('Hai tenuto una pista falsa'), findsNothing);
    await _premi(t, 'Capitolo successivo');
    expect(find.text('Dove eravamo'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Accusa senza movente modificabile fino alla conferma · 320×568 al 130%',
      (t) async {
    final g = await _riapri(t, caso);
    final prima = g.progressi.monete;
    await _premi(t, 'Leo');
    expect(find.text('Avevi escluso questa persona.'), findsOneWidget);
    expect(find.text(_finale), findsNothing);
    expect(find.text(_epilogo), findsNothing);
    await _premi(t, 'Annulla');
    expect(g.progressi.monete, prima);
    expect(SegnalibroStorie.leggi(g, 'indagine')['fase'], 'accusa');
    await _premi(t, 'Eva');
    expect(find.text('Avevi escluso questa persona.'), findsNothing);
    await _premi(t, 'Conferma');
    expect(SegnalibroStorie.leggi(g, 'indagine'), isEmpty);
    expect(find.text('La tua ipotesi · Eva'), findsOneWidget);
    expect(find.text('Il colpevole era Ada.'), findsOneWidget);
    await _vedi(t, _finale);
    await _vedi(t, 'Hai tenuto una pista falsa');
    await _vedi(t, _prova);
    await _vedi(t, 'Capitolo 2');
    expect(find.text('Hai scartato un indizio utile'), findsWidgets);
    await _vedi(t, _epilogo);
    expect(g.progressi.monete, prima);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Anche un mistero richiede conferma esplicita', (t) async {
    const mistero = Caso('Il fischio', 'Al molo.', _capitoli,
        sospettati: _persone,
        tipo: 'mistero',
        domanda: 'Qual era la fonte?',
        colpevole: 'Il vento',
        spiegazioni: ['Il vento', 'Una nave', 'Il treno']);
    final g = await _riapri(t, mistero);
    final prima = g.progressi.monete;
    await _premi(t, 'Una nave');
    expect(find.text('Confermi la spiegazione?'), findsOneWidget);
    await _premi(t, 'Annulla');
    expect(g.progressi.monete, prima);
    await _premi(t, 'Il vento');
    await _premi(t, 'Conferma');
    expect(find.text('Mistero risolto!'), findsOneWidget);
    expect(g.progressi.monete, prima + 20);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
