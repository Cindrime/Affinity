import 'package:affinity/schermate/admin.dart';
import 'package:affinity/schermate/admin_contenuti.dart';
import 'package:affinity/schermate/admin_ricerca.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets(
      'Registro azioni trova il nome come mostrato e consente di cancellare il filtro',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => SchermataAdmin(
                gioco: g,
                dettaglio: true,
                schedaIniziale: 14,
                registroProva: [
                  {
                    'azione': 'Aperto',
                    'chi': 'Andrei',
                    'quando': DateTime.now().millisecondsSinceEpoch
                  },
                  {
                    'azione': 'Chiuso',
                    'chi': '@Mira',
                    'quando': DateTime(2020, 1, 1).millisecondsSinceEpoch
                  },
                ]),
        (_) async => http.Response('{}', 503));
    await t.enterText(find.byType(TextField), ' @andrei ');
    await t.pump();
    expect(find.text('Aperto'), findsOneWidget);
    expect(find.text('Chiuso'), findsNothing);
    await t.tap(find.byTooltip('Cancella ricerca'));
    await t.pump();
    expect(find.text('1 gennaio 2020'), findsOneWidget);
    expect(find.textContaining('@Mira'), findsOneWidget);
    expect(find.textContaining('@@'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Un manifesto mancante impedisce di salvare regole vuote e consente un nuovo tentativo',
      (t) async {
    var carichi = 0;
    await apriVista(t, 'it', (g) => Scaffold(body: ContenutiAdmin(gioco: g)),
        (r) async {
      if (r.url.path == '/api/gestione/aspetto') carichi++;
      return http.Response('{}', 200);
    }, registrato: true);
    expect(find.text('Ordine'), findsNothing);
    expect(find.text('Nuovo avviso'), findsNothing);
    expect(carichi, 1);
    await t.tap(find.text('Riprova'));
    await t.pumpAndSettle();
    expect(carichi, 2);
    expect(find.text('Riprova'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Ricerca enigmi non chiude il modulo con una lettera sola e tastiera aperta',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => Scaffold(
            body: Center(child: TastoCreaConRicerca(gioco: g, onFatto: () {}))),
        (_) async => http.Response('{}', 503));
    await t.tap(find.text('Crea con ricerca'));
    await t.pumpAndSettle();
    t.view.viewInsets = const FakeViewPadding(bottom: 180);
    await t.pumpAndSettle();
    final parola = find.byKey(const Key('ricerca-parola'));
    await t.enterText(parola, 'M');
    await t.tap(find.text('Cerca e crea'));
    await t.pumpAndSettle();
    expect(find.text('Scrivi almeno due caratteri.'), findsOneWidget);
    expect(parola, findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Interruttore senza conferma del server ripristina lo stato',
      (t) async {
    var chiamate = 0;
    await apriVista(t, 'it', (g) => Scaffold(body: AdminInterruttori(gioco: g)),
        (r) async {
      if (r.url.path != '/api/gestione/interruttori')
        return http.Response('{}', 503);
      chiamate++;
      if (chiamate > 1) return http.Response('{"ok":true}', 200);
      return http.Response(
          '{"ok":true,"sezioni":[{"id":"test","nome":"Giochi"}],"voci":[{"id":"prova","sezione":"test","nome":"Prova","modificabile":true,"acceso":true,"cosa":"Partita di prova"}]}',
          200);
    }, registrato: true);
    final controllo = find.byType(Switch);
    await t.scrollUntilVisible(controllo, 100,
        scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    await t.tap(controllo);
    await t.pumpAndSettle();
    expect(chiamate, 2);
    expect(t.widget<Switch>(controllo).value, isTrue);
    expect(find.textContaining('Modifica non confermata'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Regole in uno schermo stretto non sovrappone i due selettori',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => SchermataAdmin(gioco: g, schedaIniziale: 13, dettaglio: true),
        (r) async => http.Response('{"ok":true,"manifesto":{}}', 200),
        registrato: true);
    final tab = find.text('Regole');
    await t.ensureVisible(tab);
    await t.pump();
    await t.tap(tab);
    await t.pumpAndSettle();
    final chip = find.text('Frase tradotta');
    expect(chip, findsOneWidget);
    await t.tap(chip);
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    await t.pumpWidget(const SizedBox());
  });
}
