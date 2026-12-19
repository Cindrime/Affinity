import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/premi.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/ricompensa_esito.dart';
import 'package:affinity/widget/sblocco_raro.dart';
import 'package:affinity/widget/portale_premio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Livello e saldo finali leggibili da subito, nessuna mutazione',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final p = Progressi(await SharedPreferences.getInstance())..punti = 440;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(children: [
      ProgressoEsito(
          progressi: p, guadagno: 85, nuovoLivello: true, anima: true),
      const MoneteEsito(24, anima: true),
    ]))));
    expect(find.text('Liv. 2'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 650));
    await t.pump(const Duration(milliseconds: 140));
    await t.pumpAndSettle();
    expect(p.punti, 440);
    expect(t.takeException(), isNull);
  });

  for (final accessibile in [false, true]) {
    testWidgets(
        'Premio raro con lettore attivo $accessibile, chiusura immediata',
        (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final qualita = GraficaVfx.qualita.value;
      GraficaVfx.qualita.value = QualitaVfx.eco;
      addTearDown(() => GraficaVfx.qualita.value = qualita);
      var completato = false;
      await t.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              accessibleNavigation: accessibile,
              textScaler: TextScaler.linear(1.5)),
          child: child!,
        ),
        home: const Scaffold(body: Text('Menu')),
      ));
      mostraSbloccoRaro(t.element(find.text('Menu')), premiBadge[20])
          .then((_) => completato = true);
      await t.pumpAndSettle();
      expect(find.byType(PortalePremio), findsNothing);
      if (accessibile) await t.pump(const Duration(seconds: 5));
      await t.ensureVisible(find.text('Tocca per continuare'));
      await t.pumpAndSettle();
      await t.tap(find.text('Tocca per continuare'));
      await t.pumpAndSettle();
      expect(completato, isTrue);
      expect(find.text('Menu'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
