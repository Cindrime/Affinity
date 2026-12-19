import 'package:affinity/schermate/amici.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/filo_di_luce.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Amici senza rating mostra solo il livello disponibile',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => SchermataAmici(gioco: g, amiciProva: const {
              'amici': [
                {'nick': 'Orione', 'livello': 4}
              ],
              'codice': 'AL42S7'
            }),
        (_) async => http.Response('{}', 503));
    final livello = find.text(tr('Liv. {livello}', {'livello': 4}));
    await t.scrollUntilVisible(livello, 90,
        scrollable: find
            .descendant(
                of: find.byType(ListView).first,
                matching: find.byType(Scrollable))
            .first);
    expect(livello, findsOneWidget);
    expect(find.textContaining('null'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 21));
  });

  testWidgets('L’invito del Club apre la scelta account anche a testo grande',
      (t) async {
    await apriVista(t, 'de', (g) => SchermataClub(gioco: g),
        (_) async => http.Response('{}', 503));
    final ingresso = find.text(tr('Accedi o crea account'));
    await t.ensureVisible(ingresso);
    await t.pumpAndSettle();
    expect(t.getSize(ingresso).width, greaterThan(0));
    await t.tap(ingresso);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(SchermataBenvenuto), findsOneWidget);
    expect(find.text(tr('Crea account')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Impostazioni mantiene il ritorno durante lo scorrimento',
      (t) async {
    await apriVista(t, 'fr', (g) => SchermataImpostazioni(gioco: g),
        (_) async => http.Response('{}', 503));
    final indietro = find.byTooltip(tr('Indietro'));
    final inizio = t.getRect(indietro);
    await t.drag(find.byType(ListView).first, const Offset(0, -420));
    await t.pumpAndSettle();
    expect(t.getRect(indietro), inizio);
    expect(inizio.shortestSide, greaterThanOrEqualTo(44));
    await t.tap(indietro);
    await t.pumpAndSettle();
    expect(find.byType(SchermataImpostazioni), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('La guida comunica il passo anche senza animazioni', (t) async {
    for (final passo in [0, 3, 5]) {
      await t.pumpWidget(MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: FiloDiLuce(passo: passo)),
        ),
      ));
      expect(t.getSemantics(find.byType(FiloDiLuce)).value, '${passo + 1} / 6');
      expect(t.binding.hasScheduledFrame, isFalse);
    }
  });
}
