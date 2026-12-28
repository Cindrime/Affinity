import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/widget/negozio_studio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final taglia in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390)
  ]) {
    testWidgets(
        'Sfondi del profilo, azioni raggiungibili con testo grande a $taglia',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      final pr = Progressi(await SharedPreferences.getInstance())
        ..posseduti.add('prova');
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = taglia;
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      const nome = 'Il cielo stellato sopra le colline di mezzanotte';
      AspettoRemoto.imposta(premi: {
        'prova': {'tipo': 'sfondo', 'nome': nome}
      });
      addTearDown(() => AspettoRemoto.imposta());
      await t.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!),
          home: Scaffold(body: ListView(children: [SfondiStudio(pr: pr)]))));
      await t.tap(find.text(nome));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final azione = find.text('Usa nel profilo');
      await t.ensureVisible(azione);
      await t.pumpAndSettle();
      expect(azione.hitTestable(), findsOneWidget);
      await t.tap(azione);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(Dialog), findsNothing);
      expect(pr.sfondoProfilo, 'prova');
    });
  }
}
