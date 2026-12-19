import 'package:affinity/schermate/espansioni.dart';
import 'package:affinity/schermate/filo.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/progetto_avventura.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/segnalibro_storie.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Un modello vuoto non sovrascrive una bozza senza conferma',
      (t) async {
    await apriVista(t, 'it', (g) => SchermataProgettoAvventura(gioco: g),
        (_) async => http.Response('{}', 503));
    final lista = find
        .descendant(
            of: find.byType(ListView).first, matching: find.byType(Scrollable))
        .first;
    final azione = find.text(tr('Crea un modello vuoto'));
    await t.scrollUntilVisible(azione, 140, scrollable: lista);
    await t.pumpAndSettle();
    final campo = find.byType(EditableText).last;
    await t.enterText(campo, '{"titolo":"Salvata"}');
    await t.pump();
    await t.ensureVisible(azione);
    await t.pumpAndSettle();
    await t.tap(azione);
    await t.pumpAndSettle();
    await t.tap(find.text(tr('Mantieni')));
    await t.pumpAndSettle();
    expect(
        t.widget<EditableText>(campo).controller.text, '{"titolo":"Salvata"}');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Filo conserva la tappa lasciata e non eredita una vittoria passata',
      (t) async {
    Filo? filo;
    final g = await apriVista(t, 'it', (g) {
      filo ??= Filo.crea(g.catalogo.liberi, (e) => g.temi[e.parolaItaliana],
          g.progressi.risolti)!;
      final id = filo!.prossimo!.id;
      g.progressi.votiEnigmi[id] = 1;
      g.progressi.risolti.add(id);
      return SchermataFilo(gioco: g, filo: filo);
    }, (_) async => http.Response('{}', 503));
    final avvia = find.text(tr('Inizia il filo'));
    await t.scrollUntilVisible(avvia, 140);
    await t.pumpAndSettle();
    for (final conclusa in [false, true]) {
      await t.tap(avvia);
      await t.pumpAndSettle();
      final p = t.widget<SchermataPartita>(find.byType(SchermataPartita));
      expect(p.unoSolo, isTrue);
      if (conclusa)
        p.onFine!(Partita(p.enigma, g.sasd, modo: Modo.filo)..arrenditi());
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(filo!.esiti, conclusa ? [false] : <bool>[]);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Storie ignora segnalibri danneggiati e demo incomplete senza perdere la biblioteca',
      (t) async {
    await apriVista(t, 'it', (g) {
      SegnalibroStorie.scrivi(g, 'mondo', {'livello': 'stale'});
      SegnalibroStorie.scrivi(g, 'indagine', {
        'caso': {'titolo': 'Errore'},
        'capitolo': null
      });
      return SchermataStorie(gioco: g, catalogoProva: const [
        {
          'id': '1',
          'titolo': 'Incompleto',
          'stato': 'pronto',
          'demoGiocata': true
        },
        {'id': '2', 'titolo': 'Non valido', 'stato': 'pronto', 'demo': {}},
        {'id': '3', 'titolo': 'Acquistato', 'possiede': true}
      ]);
    }, (_) async => http.Response('{}', 503));
    expect(find.text('Errore'), findsNothing);
    expect(find.text(tr('Prova la prima tappa')), findsNothing);
    await t.scrollUntilVisible(find.text('Acquistato'), 140);
    expect(find.text('Acquistato'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Un prezzo nullo o negativo non genera un pulsante di acquisto',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => EspansioniNegozio(
                gioco: g,
                storie: true,
                soloBiblioteca: true,
                catalogoProva: const [
                  {
                    'id': 'a',
                    'titolo': 'Prova',
                    'stato': 'pronto',
                    'prezzoMonete': 0
                  },
                  {
                    'id': 'b',
                    'titolo': 'Prezzo',
                    'stato': 'pronto',
                    'prezzoMonete': -1
                  },
                ]),
        (_) async => http.Response('{}', 503));
    await t.scrollUntilVisible(find.text('Prezzo'), 120);
    await t.pumpAndSettle();
    expect(find.text(tr('Prezzo non disponibile')), findsNWidgets(2));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
