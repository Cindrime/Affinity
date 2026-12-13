import 'package:affinity/servizi/dati.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (prima, dopo, oggi) in [
    ('2026-03-29','2026-03-31',DateTime(2026,4,1)),
    ('2026-10-25','2026-10-27',DateTime(2026,10,28)),
  ]) {
    test('Un giorno saltato senza scudi, $prima. Eseguire anche con TZ=Europe/Rome', () async {
      SharedPreferences.setMockInitialValues({});
      final p = Progressi(await SharedPreferences.getInstance());
      p.ultimaDaily = prima;
      p.serieDaily = 5;
      p.scudi = 0;
      expect(await p.recuperaDaily(dopo, oggi), 1);
      expect(await p.recuperaDaily(dopo, oggi), 0);
    });
  }
}
