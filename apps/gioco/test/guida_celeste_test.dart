import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/widget/scheletro.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('La guida segue gli aiuti anche prima del primo tentativo',
      (t) async {
    final esiti = <(String, int, int)>[];
    await apriVista(
        t,
        'it',
        (g) => Allenamento(
              gioco: g,
              enigma: primoEnigma,
              titolo: 'Prima parola',
              guidata: true,
              esci: () {},
              azioni: (_) => const SizedBox(),
              onFine: (esito, tentativi, aiuti) =>
                  esiti.add((esito, tentativi, aiuti)),
            ),
        (_) async => http.Response('{}', 503));
    expect(find.textContaining('Sono Surrexi.'), findsOneWidget);
    for (final nome in ['Altro indizio', 'Dammi una lettera']) {
      final aiuto = find.text(nome);
      await t.ensureVisible(aiuto);
      await t.pump();
      await t.tap(aiuto);
      await t.pump();
      expect(find.textContaining('Sono Surrexi.'), findsNothing);
      expect(
          find.textContaining(nome == 'Altro indizio'
              ? 'Metti insieme gli indizi.'
              : 'Guarda come inizia'),
          findsOneWidget);
    }
    for (final l in primoEnigma.parola.split('')) {
      t.widget<Tastiera>(find.byType(Tastiera)).onLettera(l);
      await t.pump();
    }
    t.widget<Tastiera>(find.byType(Tastiera)).onInvio();
    await t.pump();
    expect(esiti, [('vinta', 1, 2)]);
    expect(find.textContaining('al primo colpo!'), findsOneWidget);
    expect(find.textContaining('1 tentativi'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets(
      'Il caricamento coperto disattiva il ciclo e conserva il contenuto',
      (t) async {
    Widget pagina(bool visibile) => Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
            data: const MediaQueryData(),
            child: TickerMode(
                enabled: visibile, child: const Scheletro.inLinea(righe: 2))));
    for (final acceso in [true, false, true]) {
      await t.pumpWidget(pagina(acceso));
      expect(
          find.byType(FadeTransition), acceso ? findsOneWidget : findsNothing);
      expect(find.bySemanticsLabel('Caricamento…'), findsOneWidget);
    }
    await t.pumpWidget(const SizedBox());
  });
}
