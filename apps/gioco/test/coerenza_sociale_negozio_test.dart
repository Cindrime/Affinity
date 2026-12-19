import 'dart:convert';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/parla_aethra.dart';
import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/schermate/sociale.dart';
import 'package:affinity/servizi/disponibilita_aethra.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/pubblicita.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Club blocca acquisti senza saldo e rilegge i gettoni',
      (t) async {
    var letture = 0;
    await apriVista(t, 'it', (g) => SchermataClub(gioco: g), (req) async {
      if (!req.url.path.endsWith('/club')) return http.Response('{}', 200);
      return http.Response(
          jsonEncode({
            'club': {
              'nome': 'Orione',
              'sigla': 'ORI',
              'ruolo': 'capo',
              'acquisti': [],
              'livello': 4,
              'xp': 1,
              'xpProssimo': 64,
              'lega': 1,
              'cassa': 40,
              'posizione': 3,
              'punti': 0,
              'obiettivo': 2400,
              'diario': [],
              'serie': 0,
              'membri': [],
              'missioni': [],
              'giorni': {},
              'stelle': [],
              if (++letture > 1) 'gettoni': 45,
            }
          }),
          200);
    }, registrato: true);
    await t.scrollUntilVisible(find.text('Negozio'), 125,
        scrollable: find.byType(Scrollable).first);
    await t.pumpAndSettle();
    await t.tap(find.text('Negozio'));
    await t.pumpAndSettle();
    expect(find.textContaining('null'), findsNothing);
    expect(find.text('Saldo del club non disponibile.'), findsOneWidget);
    TextButton prezzo(String cifra) => t.widget<TextButton>(
        find.ancestor(of: find.text(cifra), matching: find.byType(TextButton)));
    expect(prezzo('30').onPressed, isNull);
    await t.tap(find.text('Riprova'));
    await t.pumpAndSettle();
    expect(find.text('45 gettoni club'), findsOneWidget);
    expect(prezzo('30').onPressed, isNotNull);
    expect(prezzo('60').onPressed, isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Ruota distingue il video spento dal giro già utilizzato',
      (t) async {
    final g = await apriVista(t, 'it', (g) {
      g.pubblicita.regole.value =
          const RegolePubblicita(guadagni: true, premioRuota: false);
      return SchermataRuota(gioco: g);
    }, (_) async => http.Response('{}', 503));
    expect(find.text('Giro con video disponibile'), findsNothing);
    expect(find.text('Video non disponibile ora. Riprova tra poco.'),
        findsOneWidget);
    expect(find.text('GIÀ USATO'), findsNothing);
    final gratuito = find.text('GIRO GRATUITO');
    expect(
        t
            .widget<InkWell>(find
                .ancestor(of: gratuito, matching: find.byType(InkWell))
                .first)
            .onTap,
        isNull);
    g.pubblicita.regole.value = const RegolePubblicita(guadagni: false);
    await t.pump();
    expect(find.text('Giro gratuito disponibile'), findsOneWidget);
    expect(
        t
            .widget<InkWell>(find
                .ancestor(of: gratuito, matching: find.byType(InkWell))
                .first)
            .onTap,
        isNotNull);
    final prima = premiRuota.first.nome;
    await t.runAsync(() => Lingua.scegli('de'));
    expect(premiRuota.first.nome, tr('20 monete'));
    expect(premiRuota.first.nome, isNot(prima));
    await t.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Le attività corrotte non vengono presentate come una lista vuota',
      (t) async {
    await apriVista(t, 'it', (g) => SchermataAttivita(gioco: g),
        (_) async => http.Response('{"attivita":false}', 200),
        registrato: true);
    await t.pump();
    expect(find.text('Riprova'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
  testWidgets('Surrexi offre il recupero se manca la fine della stagione',
      (t) async {
    addTearDown(() => serviziSurrexi.value = ServiziSurrexi.spenti);
    var letture = 0;
    await apriVista(t, 'it', (g) {
      serviziSurrexi.value = const ServiziSurrexi(chat: 'monete');
      return SchermataParlaAethra(gioco: g);
    }, (req) async {
      if (req.url.path.endsWith('/surrexi-giocatori'))
        return http.Response('{"chat":"monete"}', 200);
      if (req.url.path.endsWith('/aethra-stato'))
        return http.Response(
            ++letture == 1
                ? '{"fineStagione":""}'
                : '{"puoParlare":true,"crediti":12}',
            200);
      return http.Response('{}', 503);
    }, registrato: true);
    await t.pump();
    expect(find.text('Data non disponibile'), findsOneWidget);
    await t.tap(find.text('Riprova'));
    await t.pump();
    await t.pump();
    expect(find.byType(TextField), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
  testWidgets(
      'Due pressioni sulla stessa offerta impegnano le monete una sola volta',
      (t) async {
    final g = await apriVista(t, 'it', (g) {
      g.progressi.monete = 800;
      return SchermataNegozio(gioco: g);
    }, (_) async => http.Response('{}', 503));
    await t.tap(find.text('Aiuti').first);
    await t.pumpAndSettle();
    final titolo = find.text('Pacchetto Esploratore');
    await t.ensureVisible(titolo);
    await t.pump();
    final gesto = t.widget<GestureDetector>(find
        .ancestor(of: titolo, matching: find.byType(GestureDetector))
        .first);
    final iniziali = g.progressi.gettoni;
    gesto.onTap!();
    gesto.onTap!();
    await t.pumpAndSettle();
    expect(g.progressi.monete, 550);
    expect(g.progressi.gettoni, iniziali + 5);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
