import 'package:affinity/schermate/club.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/widget/progresso_sociale.dart';
import 'package:affinity/widget/salone.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Club rappresenta la stessa frazione XP nei numeri e nella barra',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => SchermataClub(gioco: g, prova: const {
              'club': {
                'nome': 'Orione',
                'sigla': 'ORI',
                'ruolo': 'capo',
                'livello': 4,
                'xp': 41,
                'xpProssimo': 64,
                'lega': 1,
                'cassa': 420,
                'posizione': 3,
                'punti': 1250,
                'obiettivo': 2400,
                'serie': 4
              }
            }),
        (_) async => http.Response('{}', 503));
    expect(find.text('41/64 xp'), findsOneWidget);
    final barra = find.byType(ProgressoSociale).first;
    expect(t.widget<ProgressoSociale>(barra).valore, 41 / 64);
    expect(t.getSize(barra).width, greaterThan(230));
    final attivita = find.widgetWithText(ChoiceChip, 'Attività');
    await t.ensureVisible(attivita);
    await t.pumpAndSettle();
    await t.tap(attivita);
    await t.pumpAndSettle();
    expect(find.text('Serie di 4 giorni'), findsOneWidget);
    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Profilo a zero XP con barra intera e selettore fermo al cambio scheda',
      (t) async {
    await apriVista(t, 'it', (g) => SchermataProfilo(gioco: g),
        (_) async => http.Response('{}', 503));
    t.view.physicalSize = const Size(430, 932);
    t.platformDispatcher.textScaleFactorTestValue = 1;
    await t.pumpAndSettle();
    final barra = find.byType(ProgressoSociale);
    expect(t.widget<ProgressoSociale>(barra).valore, 0);
    expect(t.getSize(barra).width, greaterThan(320));
    final scelta = find.widgetWithText(ChoiceChip, 'Statistiche');
    await t.ensureVisible(scelta);
    await t.pumpAndSettle();
    final altezza = t.getTopLeft(scelta).dy;
    await t.tap(scelta);
    await t.pumpAndSettle();
    expect(t.widget<ChoiceChip>(scelta).selected, isTrue);
    expect(t.getTopLeft(scelta).dy, closeTo(altezza, .1));
    expect(t.getTopLeft(find.text('perfetti')).dy, greaterThan(altezza));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Il selettore parzialmente tagliato torna visibile al tocco',
      (t) async {
    var tocchi = 0;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
      body: Center(
          child: SizedBox(
        width: 260,
        height: 60,
        child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              const SizedBox(width: 218),
              SceltaSalone(testo: 'Club', attiva: false, onTap: () => tocchi++),
              const SizedBox(width: 100),
            ])),
      )),
    )));
    final scelta = find.byType(ChoiceChip);
    final vista = t.getRect(find.byType(SingleChildScrollView));
    final prima = t.getRect(scelta);
    expect(prima.right, greaterThan(vista.right));
    expect(prima.height, greaterThanOrEqualTo(48));
    await t.tapAt(Offset(prima.left + 15, prima.center.dy));
    await t.pumpAndSettle();
    expect(tocchi, 1);
    expect(t.getRect(scelta).right, lessThanOrEqualTo(vista.right));
    expect(t.getRect(scelta).left, greaterThanOrEqualTo(vista.left));
  });
}
