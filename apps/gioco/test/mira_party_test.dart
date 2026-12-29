import 'package:affinity/schermate/party.dart';
import 'package:affinity/schermate/party_hub.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  test('Il codice TV è di cinque cifre e non può cambiare percorso', () {
    expect(codicePartyValido('00123'), isTrue);
    for (final codice in [
      '1234',
      '123456',
      '12 34',
      'a1234',
      '../12',
      '12345#'
    ]) {
      expect(codicePartyValido(codice), isFalse);
    }
  });

  test('Punti del round e rivincita con squadre, ordine ruotato e dati nuovi',
      () {
    final imp = ImpostazioniParty()
      ..squadre = true
      ..round = ['classic', 'bomba']
      ..difficolta = -150
      ..secondi = 15
      ..giocatori = [
        for (var i = 0; i < 4; i++)
          GiocatoreParty('G$i', 'A$i')
            ..squadra = i % 2
            ..scudo = true
            ..punti = 90,
      ];
    final uno = imp.giocatori.first, due = imp.giocatori[1];
    imp.momenti.apriRound(imp, 1);
    uno.punti -= 50;
    due.punti += 100;
    imp.momenti.impostore(due);
    imp.momenti.chiudiRound(imp);
    expect(imp.momenti.variazione(uno), -50);
    expect(imp.momenti.variazione(due), 100);
    final nuova = imp.rivincita();
    expect(nuova.giocatori.map((g) => g.nome), ['G1', 'G2', 'G3', 'G0']);
    expect(nuova.giocatori.map((g) => g.ritratto), ['A1', 'A2', 'A3', 'A0']);
    expect(nuova.giocatori.map((g) => g.squadra), [1, 0, 1, 0]);
    expect(nuova.squadre, isTrue);
    expect(nuova.round, imp.round);
    expect(nuova.secondi, 15);
    expect(nuova.difficolta, -150);
    expect(nuova.momenti.scene, isEmpty);
    expect(nuova.giocatori.every((g) => g.punti == 0 && !g.scudo), isTrue);
    expect(imp.momenti.scene.single.sorpresa, due.nome);
    expect(due.punti, 190);
  });

  testWidgets('Un codice TV mantiene gli zeri e l’interruttore blocca l’avvio',
      (t) async {
    addTearDown(() => AspettoRemoto.imposta());
    await apriVista(t, 'it', (g) => SchermataPartyHub(gioco: g),
        (_) async => http.Response('{}', 503));
    const browser = MethodChannel('plugins.flutter.io/url_launcher');
    final richieste = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(browser,
        (call) async {
      richieste.add(call.arguments['url'] as String);
      return true;
    });
    final unisciti = find.text('Entra con codice');
    for (final apri in [true, false]) {
      await t.ensureVisible(unisciti);
      await t.pumpAndSettle();
      await t.tap(unisciti);
      await t.pumpAndSettle();
      final campo = find.byType(TextField);
      final prosegui = find.widgetWithText(FilledButton, 'Continua');
      await t.enterText(campo, '0021');
      await t.pumpAndSettle();
      expect(t.widget<FilledButton>(prosegui).onPressed, isNull);
      await t.enterText(campo, '002198');
      await t.pumpAndSettle();
      expect(t.widget<FilledButton>(prosegui).onPressed, isNull);
      await t.enterText(campo, '00219');
      if (!apri) AspettoRemoto.imposta(regole: {'funzioni.party_tv': false});
      await t.pumpAndSettle();
      await t.tap(prosegui);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(richieste, ['https://cindrime.eu/party/00219']);
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Bomba scade anche col dialogo aperto e rivincita con un solo premio',
      (t) async {
    final gioco = await apriVista(t, 'it', (g) => SchermataParty(gioco: g),
        (_) async => http.Response('{}', 503));
    t.view.physicalSize = const Size(430, 932);
    await t.pumpAndSettle();
    Future<void> premi(String testo) async {
      final quale = find.text(testo);
      if (quale.evaluate().isEmpty) {
        await t.scrollUntilVisible(quale, 150,
            scrollable: find.byType(Scrollable).first);
      }
      await t.ensureVisible(quale);
      await t.pumpAndSettle();
      await t.tap(quale);
      await t.pumpAndSettle();
    }

    await premi('Caos');
    await premi('Caos totale');
    await premi('Gran finale');
    await premi('Inizia la serata');
    expect(find.text('Mira'), findsOneWidget);
    await premi('Via!');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Chiudere la serata?'), findsOneWidget);
    await t.pump(const Duration(seconds: 60));
    await premi('Continua');
    // La miccia ha una scadenza vera: aprire il dialogo non regala tempo.
    expect(find.textContaining('La parola era'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await premi('Nuova bomba');
      await t.pump(const Duration(seconds: 55));
      await t.pumpAndSettle();
    }
    await premi('Classifica');
    await premi('Il podio!');
    final rivincita =
        find.widgetWithText(OutlinedButton, 'Rivincita con lo stesso gruppo');
    await t.scrollUntilVisible(rivincita, 130,
        scrollable: find.byType(Scrollable).first);
    final prima = gioco.progressi.monete;
    final ripeti = t.widget<OutlinedButton>(rivincita).onPressed!;
    final chiudi = t
        .widget<PulsanteOro>(
            find.widgetWithText(PulsanteOro, 'Fine serata (+30 monete)'))
        .onTap!;
    ripeti();
    chiudi();
    await t.pumpAndSettle();
    expect(gioco.progressi.monete, prima + 30);
    expect(find.text('Bomba'), findsOneWidget);
    expect(find.text('Via!'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
