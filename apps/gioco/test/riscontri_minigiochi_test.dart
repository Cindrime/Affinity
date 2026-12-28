import 'package:affinity/schermate/avventura.dart' show temaDelCatalogo;
import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/servizi/catena_giorno.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

Future<void> _scrivi(WidgetTester t, String parola) async {
  final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
  parola.split('').forEach(tastiera.onLettera);
  tastiera.onInvio();
  await t.pump();
}

void main() {
  testWidgets(
      'Catena conserva la partenza dopo un legame debole e accetta il successivo',
      (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataCatena(gioco: g),
        (_) async => http.Response('{}', 503));
    final prima =
        CatenaGiorno.inizio(DateTime.now()).parola(g.catalogo, g.sasd)!;
    final candidati = g.catalogo.liberi.map((e) => e.parola).where((p) =>
        p != prima &&
        !p.contains(' ') &&
        g.sasd.conosce(p) &&
        !g.sasd.valuta(g.perParola(prima), p).esatta &&
        !g.sasd.valuta(g.perParola(p), prima).esatta);
    final debole =
        candidati.firstWhere((p) => (legameLibero(g, prima, p) ?? 100) < 25);
    final valido =
        candidati.firstWhere((p) => (legameLibero(g, prima, p) ?? 0) >= 25);
    await _scrivi(t, debole);
    expect(find.text(prima), findsOneWidget);
    expect(find.byIcon(Icons.link_off_rounded), findsOneWidget);
    expect(find.text(debole), findsOneWidget);
    expect(
        find.text(
            '${formattaPct(legameLibero(g, prima, debole)!)} < ${formattaPct(25)}'),
        findsOneWidget);
    await _scrivi(t, valido);
    expect(find.byIcon(Icons.link_off_rounded), findsNothing);
    expect(find.text(valido), findsOneWidget);
    expect(find.text(debole), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Ordina indica la posizione di arrivo anche dopo un riordino',
      (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataOrdina(gioco: g),
        (_) async => http.Response('{}', 503));
    t.view.physicalSize = const Size(430, 932);
    await t.pump();
    ReorderableListView lista() =>
        t.widget<ReorderableListView>(find.byType(ReorderableListView));
    final ctx = t.element(find.byType(ReorderableListView));
    final parole = List.generate(lista().itemCount,
        (i) => (lista().itemBuilder(ctx, i).key as ValueKey<String>).value);
    final titolo = t
        .widgetList<Text>(find.descendant(
            of: find.byType(ReorderableListView), matching: find.byType(Text)))
        .map((w) => w.data)
        .whereType<String>();
    final centro = g.catalogo.liberi
        .firstWhere((e) => titolo.contains(e.parola.toUpperCase()))
        .parola;
    double valore(String x) =>
        g.sasd.valuta(g.perParola(centro), x).percentuale ?? 0;
    final ordine = [...parole]..sort((a, b) => valore(a).compareTo(valore(b)));
    // Mandiamo in cima la più lontana. Non dipendiamo dal mescolamento.
    lista().onReorder!(parole.indexOf(ordine.first), 0);
    await t.pump();
    await t.tap(find.text('Controlla'));
    await t.pump();
    final prima = find.byKey(ValueKey(ordine.first));
    expect(
        find.descendant(
            of: prima, matching: find.byIcon(Icons.arrow_downward_rounded)),
        findsOneWidget);
    expect(
        find.descendant(of: prima, matching: find.text('5')), findsOneWidget);
    expect(find.textContaining('Ordine giusto:'), findsOneWidget);
    t.view.physicalSize = const Size(320, 568);
    await t.pump();
    expect(t.takeException(), isNull);
    await t.tap(find.text('Avanti'));
    await t.pump();
    expect(find.textContaining('Manche 2 di 5'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Ponte mostra la migliore delle tre proposte, anche quando l’ultima è meno efficace',
      (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataPonte(gioco: g),
        (_) async => http.Response('{}', 503));
    final coppia = t
        .widgetList<ParoleIntere>(find.byType(ParoleIntere))
        .map((w) => w.testo)
        .toList();
    final a = coppia[coppia.length - 2], b = coppia.last;
    double valore(String lato, String x) =>
        g.sasd.valuta(g.perParola(lato), x).percentuale ?? 0;
    double minimo(String x) =>
        valore(a, x) < valore(b, x) ? valore(a, x) : valore(b, x);
    final scelte = g.catalogo.liberi
        .map((e) => e.parola)
        .where(
            (w) => !coppia.contains(w) && !w.contains(' ') && g.sasd.conosce(w))
        .toList();
    final migliore = scelte.firstWhere((w) => minimo(w) >= 25);
    final deboli = scelte.where((w) => minimo(w) < 25).take(2).toList();
    for (final w in [deboli.first, migliore, deboli.last]) {
      await _scrivi(t, w);
    }
    await t.pump(const Duration(seconds: 6));
    expect(find.text('Tu'), findsOneWidget);
    expect(find.text('Mira'), findsOneWidget);
    expect(find.text(migliore), findsWidgets);
    expect(find.text(formattaPct(valore(a, migliore))), findsWidgets);
    expect(find.text(formattaPct(valore(b, migliore))), findsWidgets);
    expect(find.byType(Tastiera), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(find.textContaining('Ponte 2 di 5'), findsOneWidget);
    expect(find.byType(Tastiera), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
  for (final id in ['intruso', 'ponte']) {
    testWidgets('$id fino al riepilogo · accredito unico e seconda partita',
        (t) async {
      final intruso = id == 'intruso';
      final g = await apriVista(
          t,
          'it',
          (g) =>
              intruso ? SchermataIntruso(gioco: g) : SchermataPonte(gioco: g),
          (_) async => http.Response('{}', 503));
      t.view.physicalSize = const Size(430, 932);
      await t.pump();
      final temi = {
        for (final e in g.catalogo.liberi) e.parola: temaDelCatalogo(g, e)
      };
      final prima = g.progressi.monete;
      final quante = intruso ? 10 : 5;
      final inizio = intruso ? 'Manche 1 di 10' : 'Ponte 1 di 5';
      for (var i = 1; i <= quante; i++) {
        expect(
            find.textContaining(intruso ? 'Manche $i di 10' : 'Ponte $i di 5'),
            findsOneWidget);
        if (intruso) {
          final scelte = t
              .widgetList<Text>(find.descendant(
                  of: find.byType(ListView), matching: find.byType(Text)))
              .map((w) => w.data)
              .whereType<String>()
              .where(temi.containsKey)
              .toList();
          expect(scelte, hasLength(5));
          final fuori = scelte.singleWhere(
              (w) => scelte.where((x) => temi[x] == temi[w]).length == 1);
          await t.tap(find.text(fuori));
          await t.pump();
          expect(find.textContaining('Giusto!'), findsOneWidget);
        } else {
          final titoli = t
              .widgetList<ParoleIntere>(find.byType(ParoleIntere))
              .map((w) => w.testo)
              .toList();
          final a = g.perParola(titoli[titoli.length - 2]),
              b = g.perParola(titoli.last);
          final scelte = temi.keys.where((w) =>
              !titoli.contains(w) && !w.contains(' ') && g.sasd.conosce(w));
          final parola = scelte.firstWhere(
              (w) =>
                  (g.sasd.valuta(a, w).percentuale ?? 0) >= 25 &&
                  (g.sasd.valuta(b, w).percentuale ?? 0) >= 25,
              orElse: () => scelte.first);
          await _scrivi(t, parola);
          await t.tap(find.text('Mi basta questo ponte'));
          await t.pump();
        }
        final tasto = find.text(i < quante ? 'Avanti' : 'Risultati');
        await t.tap(tasto);
        await t.tap(tasto);
        await t.pump();
        await t.pump();
      }
      final punti = g.progressi.recordMini[id]!;
      expect(punti, greaterThan(0));
      expect(g.progressi.monete, prima + moneteMinigioco(id, punti));
      await t.tap(find.text('Ancora'));
      await t.pump();
      expect(find.textContaining(inizio), findsOneWidget);
      expect(g.progressi.monete, prima + moneteMinigioco(id, punti));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
