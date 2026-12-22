import 'package:affinity/schermate/detective.dart';
import 'package:affinity/schermate/verbali_testimone.dart';
import 'package:affinity/servizi/segnalibro_storie.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

Future<void> tocca(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty)
    await t.scrollUntilVisible(f, 140,
        scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> prova(WidgetTester t, String parola) async {
  final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
  for (final l in parola.split('')) {
    tastiera.onLettera(l);
  }
  tastiera.onInvio();
  await t.pumpAndSettle();
}

Finder voce(String nome) => find.textContaining('$nome  ', findRichText: true);

void main() {
  test('Tutte le edizioni hanno le stesse prove e soluzioni digitabili', () {
    for (final l in ['it', 'en', 'fr', 'es', 'de', 'pt']) {
      final casi = verbaliPer(l);
      expect(casi.map((v) => v.id), verbali.map((v) => v.id));
      for (final (i, v) in casi.indexed) {
        expect(v.mente, verbali[i].mente);
        expect(v.voci.map((p) => p.$1), verbali[i].voci.map((p) => p.$1));
        expect(v.accetta(v.parola.toUpperCase()), isTrue);
        expect(v.accetta(v.parola.replaceAll('-', ' ')), isTrue);
        expect(v.accetta(''), isFalse);
        expect(v.accetta(casi[(i + 1) % casi.length].parola), isFalse);
        expect(v.lettere, greaterThan(2));
        if (l != 'it') {
          expect(v.scena, isNot(verbali[i].scena));
          expect(v.prova, isNot(verbali[i].prova));
        }
      }
    }
    expect(verbaliPer('es').first.accetta('brujula'), isTrue);
    expect(verbaliPer('de')[2].accetta('Violine'), isTrue);
  });

  for (final l in ['en', 'de', 'fr', 'es', 'pt']) {
    testWidgets('Due fasi di Detective in $l a testo grande', (t) async {
      final g = await apriVista(t, l, (g) => SchermataDetective(gioco: g),
          (_) async => http.Response('{}', 503));
      final v = verbaliPer(l).first;
      await tocca(t, find.text(testoVerbali(l, 'Il testimone bugiardo')));
      expect(find.text(v.titolo), findsOneWidget);
      await tocca(t, find.text(tr('Scrivi la parola')));
      await prova(t, v.parola);
      expect(find.text(v.prova), findsOneWidget);
      await tocca(t, voce(v.mente));
      await tocca(
          t, find.text(testoVerbali(l, 'Accusa {nome}', {'nome': v.mente})));
      expect(SegnalibroStorie.leggi(g, 'verbali-v1')[v.id], 2);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }

  test('Cinque testimoni distinti e un solo accusabile per soluzione', () {
    expect(verbali.map((v) => v.id).toSet().length, 5);
    for (final v in verbali) {
      expect(v.voci.length, 5);
      expect(v.voci.map((p) => p.$1).toSet().length, 5);
      expect(v.voci.where((p) => p.$1 == v.mente), hasLength(1));
      expect(v.prova, isNotEmpty);
      expect(v.spiegazione, isNotEmpty);
      for (final (_, frase) in v.voci) {
        expect(frase.toLowerCase(), isNot(contains(v.parola)));
      }
    }
  });

  testWidgets(
      'Due deduzioni offline, ripresa, errore e riapertura senza perdere il caso normale',
      (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataDetective(gioco: g),
        (_) async => http.Response('{}', 503));
    await SegnalibroStorie.scrivi(g, 'indagine', {'capitolo': 3});
    final invito = find.text('Il testimone bugiardo');
    await tocca(t, invito);
    expect(find.text('La rotta spezzata'), findsOneWidget);
    expect(find.text('La fotografia'), findsNothing);
    await tocca(t, find.text('Scrivi la parola'));
    await prova(t, 'luna');
    expect(find.text('Riprova · 7 lettere'), findsOneWidget);
    await prova(t, 'nave');
    expect(find.text('Inizia con B · 7 lettere'), findsOneWidget);
    await prova(t, 'bussola');
    expect(find.text('La fotografia'), findsOneWidget);
    expect(find.byType(Tastiera), findsNothing);
    await tocca(t, find.byTooltip('Torna ai casi'));
    expect(find.textContaining('Riprendi · 0/5'), findsOneWidget);
    await tocca(t, invito);
    expect(find.text('La fotografia'), findsOneWidget);
    await tocca(t, voce('Ada'));
    await tocca(t, find.text('Accusa Ada'));
    expect(find.textContaining('Ada dice la verità'), findsOneWidget);
    expect(SegnalibroStorie.leggi(g, 'verbali-v1')['rotta'], 1);
    await tocca(t, voce('Lino'));
    await tocca(t, find.text('Accusa Lino'));
    expect(find.text('Caso risolto · Lino ha mentito'), findsOneWidget);
    await tocca(t, find.text('Rigioca il caso'));
    expect(find.text('La fotografia'), findsNothing);
    await tocca(t, find.byTooltip('Torna ai casi'));
    expect(find.textContaining('Casi speciali · 1/5'), findsOneWidget);
    expect(SegnalibroStorie.leggi(g, 'indagine')['capitolo'], 3);
    await tocca(t, invito);
    expect(find.text('L’ultimo applauso'), findsOneWidget);
    await tocca(t, find.text('2/5'));
    await tocca(t, find.text('La rotta spezzata'));
    expect(find.text('Caso risolto · Lino ha mentito'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Cinque casi fino al ritorno in archivio su 430 × 932',
      (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataDetective(gioco: g),
        (_) async => http.Response('{}', 503));
    t.view.physicalSize = const Size(430, 932);
    t.platformDispatcher.textScaleFactorTestValue = 1;
    await t.pumpAndSettle();
    await tocca(t, find.text('Il testimone bugiardo'));
    for (final v in verbali) {
      await tocca(t, find.text('Scrivi la parola'));
      await prova(t, v.parola);
      expect(find.text(v.prova), findsOneWidget);
      await tocca(t, voce(v.mente));
      await tocca(t, find.text('Accusa ${v.mente}'));
      expect(find.text(v.spiegazione), findsOneWidget);
      expect(SegnalibroStorie.leggi(g, 'verbali-v1')[v.id], 2);
      await tocca(
          t, find.text(v == verbali.last ? 'Torna ai casi' : 'Prossimo caso'));
    }
    expect(find.textContaining('Casi speciali · 5/5'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
