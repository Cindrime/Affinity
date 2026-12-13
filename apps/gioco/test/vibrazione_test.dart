import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:affinity/servizi/effetti.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final colpi = <String>[];

  setUp(() {
    colpi.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') colpi.add(call.arguments as String);
      return null;
    });
  });

  tearDown(() => Effetti.vibrazioni = true);

  test('tentativo freddo leggero, caldo medio, stessa soglia del suono', () {
    expect(Effetti.forzaTentativo(10), 1);
    expect(Effetti.forzaTentativo(59.9), 1);
    expect(Effetti.forzaTentativo(60), 2);
    expect(Effetti.forzaTentativo(95), 2);
  });

  testWidgets('la soluzione dà tre colpi forti', (tester) async {
    Effetti.vibraSoluzione();
    await tester.pump(const Duration(milliseconds: 400));
    expect(colpi, List.filled(3, 'HapticFeedbackType.heavyImpact'));
  });

  testWidgets('tentativo vicino: doppio colpo medio; lontano: uno leggero', (tester) async {
    Effetti.tentativo(80);
    await tester.pump(const Duration(milliseconds: 300));
    expect(colpi, List.filled(2, 'HapticFeedbackType.mediumImpact'));
    colpi.clear();
    Effetti.tentativo(20);
    await tester.pump(const Duration(milliseconds: 300));
    expect(colpi, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('con le vibrazioni spente non vibra niente', (tester) async {
    Effetti.vibrazioni = false;
    Effetti.vibra(1);
    Effetti.vibraSoluzione();
    Effetti.provaVibrazioni();
    await tester.pump(const Duration(seconds: 2));
    expect(colpi, isEmpty);
  });

  testWidgets('la prova nelle impostazioni fa sentire i tre livelli', (tester) async {
    Effetti.provaVibrazioni();
    await tester.pump(const Duration(seconds: 2));
    expect(colpi, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.mediumImpact',
      ...List.filled(3, 'HapticFeedbackType.heavyImpact'),
    ]);
  });
}
