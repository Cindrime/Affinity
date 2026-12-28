import 'package:affinity/schermate/tempo_locale.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'La miccia scade in pausa senza vibrazioni e si risolve una sola volta al rientro',
      (t) async {
    final transizione = t.binding.handleAppLifecycleStateChanged;
    transizione(AppLifecycleState.resumed);
    final chiamate = <int>[];
    final conto =
        TempoLocale(30, chiamate.add, segreto: true, ora: t.binding.clock.now);
    addTearDown(() {
      conto.dispose();
      transizione(AppLifecycleState.resumed);
    });
    await t.pump(const Duration(seconds: 28));
    expect(chiamate, isEmpty);
    transizione(AppLifecycleState.inactive);
    await t.pump(const Duration(minutes: 2));
    expect(chiamate, isEmpty);
    transizione(AppLifecycleState.resumed);
    expect(chiamate, [0]);
    transizione(AppLifecycleState.inactive);
    transizione(AppLifecycleState.resumed);
    await t.pump(const Duration(minutes: 1));
    expect(chiamate, [0]);
  });

  testWidgets(
      'Turni e LOKI recuperano il tempo trascorso senza raffiche al rientro',
      (t) async {
    final transizione = t.binding.handleAppLifecycleStateChanged;
    transizione(AppLifecycleState.resumed);
    final chiamate = <int>[];
    final conto = TempoLocale(10, chiamate.add, ora: t.binding.clock.now);
    addTearDown(() {
      conto.dispose();
      transizione(AppLifecycleState.resumed);
    });
    await t.pump(const Duration(milliseconds: 1250));
    expect(chiamate, [9]);
    transizione(AppLifecycleState.inactive);
    await t.pump(const Duration(milliseconds: 6400));
    expect(chiamate, [9]);
    transizione(AppLifecycleState.resumed);
    expect(chiamate, [9, 3]);
    await t.pump(const Duration(milliseconds: 350));
    expect(chiamate, [9, 3, 2]);
    await t.pump(const Duration(seconds: 10));
    expect(chiamate, [9, 3, 2, 1, 0]);
  });

  testWidgets('Un turno chiuso durante la pausa non scatta alla riapertura',
      (t) async {
    final transizione = t.binding.handleAppLifecycleStateChanged;
    transizione(AppLifecycleState.resumed);
    final chiamate = <int>[];
    final conto = TempoLocale(10, chiamate.add, ora: t.binding.clock.now);
    transizione(AppLifecycleState.inactive);
    conto.dispose();
    transizione(AppLifecycleState.resumed);
    await t.pump(const Duration(minutes: 1));
    expect(chiamate, isEmpty);
  });
}
