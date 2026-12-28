import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets(
      'Classica · record, ripetizione, correzione recuperabile e bozza locale',
      (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = await preparaGioco(t);
    final e = g.catalogo.base.firstWhere((e) => e.parola == 'candela');
    late Partita p;
    Widget pagina({String? chiave}) => MaterialApp(
        theme: temaAffinity,
        home: SchermataPartita(
          key: UniqueKey(),
          gioco: g,
          enigma: e,
          modo: Modo.classic,
          classica: true,
          allenamentoOffline: true,
          chiaveBozzaDuello: chiave,
          onMossa: (x) => p = x,
        ));
    await t.pumpWidget(pagina());
    Tastiera tastiera() => t.widget<Tastiera>(find.byType(Tastiera));
    Future<void> scrivi(String parola, {bool invia = true}) async {
      for (final c in parola.split('')) {
        tastiera().onLettera(c);
      }
      await t.pump();
      if (invia) {
        tastiera().onInvio();
        await t.pump();
      }
    }

    await scrivi('tamburo');
    await scrivi('fiamma');
    expect(p.tentativi, hasLength(2));
    await t.pump(const Duration(seconds: 2));
    expect(find.textContaining('Supera «tamburo»'), findsOneWidget);
    await scrivi('tamburo', invia: false);
    expect(find.text('↺ ${formattaPct(p.tentativi.first.percentuale)}'),
        findsOneWidget);
    tastiera().onInvio();
    await t.pump();
    expect(p.tentativi, hasLength(2));
    await scrivi('mattite');
    await t.pump(const Duration(milliseconds: 100));
    expect(p.tentativi.last.parola, 'matite');
    final ripristina = find.byTooltip('Ripristina «mattite»');
    expect(ripristina, findsOneWidget);
    final n = p.tentativi.length;
    await t.tap(ripristina);
    await t.pump();
    expect(find.text('mattite'), findsOneWidget);
    expect(p.tentativi, hasLength(n));
    tastiera().onCancella();
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(pagina());
    expect(find.text('mattit'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(pagina(chiave: 'duello-altro'));
    expect(find.text('mattit'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 4));
  });
  testWidgets(
      'Avventura · recupero, massimo stelle prima e dopo il terzo indizio',
      (t) async {
    final g = await apriVista(t, 'it', (g) {
      final m = mondiAvventura(g).first;
      for (final (i, n) in [2, 1, 3].indexed) {
        g.progressi.avventura[m.tappe[i]] = n;
      }
      return SchermataAvventura(gioco: g);
    }, (_) async => http.Response('{}', 503));
    final m = mondiAvventura(g).first;
    expect(
        recuperiStelle(m, g.progressi.avventura).map((r) => r.indice), [1, 0]);
    await t.tap(find.text('Recupera stelle'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Stelle mancanti · 24'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('recupera-1')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 550));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(t.widget<SchermataPartita>(find.byType(SchermataPartita)).enigma.id,
        m.livelli[1].id);
    for (final n in [2, 3]) {
      for (final etichetta in ['Indizio', 'Tocca ancora']) {
        final bottone = find.text(etichetta);
        await t.ensureVisible(bottone);
        await t.pump();
        await t.tap(bottone);
        await t.pump();
      }
      expect(
          find.text('Stelle · 3 → 2'), n == 2 ? findsOneWidget : findsNothing);
    }
    expect(g.progressi.avventura[m.tappe[1]], 1);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
