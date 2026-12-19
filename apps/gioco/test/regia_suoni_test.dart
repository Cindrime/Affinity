import 'package:affinity/servizi/effetti.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final colpi = <String>[];
  setUp(() {
    colpi.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        colpi.add(call.arguments as String);
      }
      return null;
    });
  });
  tearDown(() {
    Effetti.suoni = true;
    Effetti.vibrazioni = true;
  });

  testWidgets('Un esito rapido sostituisce il tocco di invio', (t) async {
    Effetti.tasto(invio: true);
    await t.pump(const Duration(milliseconds: 15));
    Effetti.tentativo(96, record: true);
    await t.pump(const Duration(milliseconds: 100));
    expect(colpi, List.filled(2, 'HapticFeedbackType.mediumImpact'));
  });

  testWidgets('Invio senza risposta immediata mantiene il tocco', (t) async {
    Effetti.tasto(invio: true);
    await t.pump(const Duration(milliseconds: 45));
    expect(colpi, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('Spegnere le vibrazioni annulla gli impulsi in attesa',
      (t) async {
    Effetti.tentativo(65, record: true);
    Effetti.tasto(invio: true);
    await Effetti.imposta(vibrazioni: false);
    await Effetti.imposta(vibrazioni: true);
    await t.pump(const Duration(milliseconds: 180));
    expect(colpi, ['HapticFeedbackType.mediumImpact']);
  });

  testWidgets('Una resa annulla la seconda pulsazione anche in silenzioso',
      (t) async {
    Effetti.suoni = false;
    Effetti.tentativo(84);
    await Effetti.suono('persa');
    await t.pump(const Duration(milliseconds: 180));
    expect(colpi, ['HapticFeedbackType.mediumImpact']);
  });

  test('Campioni di record, indizio e primo colpo presenti nel bundle',
      () async {
    for (final nome in [
      'indizio',
      'primo_colpo',
      'risposta_guida',
      'grado',
      'raro',
      for (int i = 1; i <= 6; i++) 'scia_$i'
    ]) {
      final audio = await rootBundle.load('assets/suoni/$nome.mp3');
      expect(audio.lengthInBytes, greaterThan(1024), reason: nome);
    }
  });
}
