// Su installazione pulita con R9 firmato. Nessun test double del canale.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const bridge = MethodChannel('allusive/r8');
  testWidgets('R9 reale su iOS, identità e riuso della stessa coppia', (_) async {
    for (final (locale, s, w) in [
      ('it', 'candela', 'fuoco'),
      ('pt-BR', 'vela', 'fogo'),
    ]) {
      Future<Map<String,dynamic>?> call(bool fresh) =>
          bridge.invokeMapMethod<String,dynamic>('score', {
            'locale': locale, 'solution': s, 'guess': w, 'fresh': fresh,
          });
      final first = (await call(true))!;
      expect(first['source'], 'native-ed');
      expect(first['encoded'], 4);
      expect(first['version'], 'r9-ed-8079056ea689-hh8-v1');
      expect(first['cents'], inInclusiveRange(0, 9999));
      final hit = (await call(false))!;
      expect(hit['source'], 'cache');
      expect(hit['version'], first['version']);
      expect(hit['cents'], first['cents']);
      await expectLater(call(true), throwsA(isA<PlatformException>()
          .having((x) => x.code, 'code', 'seen')));
    }
  });
}
