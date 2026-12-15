import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/online.dart';
import 'package:affinity/servizi/notifiche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  tearDown(() => Notifiche.apertura.value = null);
  test('Daily e sette avvisi di serie, torneo e ID estranei', () {
    for (final id in [1, 101, 102, 103, 104, 105, 106, 107]) {
      Notifiche.tocco(id);
      expect(Notifiche.apertura.value, DestinazioneLocale.daily);
      Notifiche.apertura.value = null;
    }
    for (final id in [null, 0, 3, 100, 108]) {
      Notifiche.tocco(id);
      expect(Notifiche.apertura.value, isNull);
    }
    Notifiche.tocco(2);
    expect(Notifiche.apertura.value, DestinazioneLocale.serale);
  });
  testWidgets('Tocco prima della Home e nuovo tocco a schermata coperta', (t) async {
    Notifiche.tocco(2);
    final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 200)));
    await t.pumpWidget(MaterialApp(home: SchermataHome(gioco: g)));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(SchermataTorneo), findsOneWidget);
    expect(Notifiche.apertura.value, isNull);
    Notifiche.tocco(1);
    await t.pump();
    expect(Notifiche.apertura.value, DestinazioneLocale.daily);
    Navigator.pop(t.element(find.byType(SchermataTorneo)));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(Notifiche.apertura.value, isNull);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
