import 'package:affinity/servizi/dati.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<Progressi> nuovi() async {
    SharedPreferences.setMockInitialValues({});
    return Progressi(await SharedPreferences.getInstance());
  }

  test('Recuperare i giorni saltati ricuce la serie di chi giocava già prima', () async {
    final p = await nuovi();
    p.ultimaDaily = '2026-12-03';
    p.serieDaily = 10;
    final oggi = DateTime(2026, 12, 6);
    expect(p.dailyGiocato('2026-12-04'), isFalse);
    expect(await p.recuperaDaily('2026-12-04', oggi), 11);
    expect(await p.recuperaDaily('2026-12-05', oggi), 12);
    expect(p.ultimaDaily, '2026-12-05');
    expect(p.recordSerie, 12);
    expect(p.dailyGiocato('2026-12-04'), isTrue);
    // già giocato, oggi o troppo vecchio: non cambia nulla
    expect(await p.recuperaDaily('2026-12-04', oggi), 0);
    expect(await p.recuperaDaily('2026-12-06', oggi), 0);
    expect(await p.recuperaDaily('2026-11-01', oggi), 0);
    // si salva sul telefono
    final dopo = Progressi(await SharedPreferences.getInstance());
    expect(dopo.giorniDaily['2026-12-05'], 12);
  });

  test('Un buco recuperato dopo riporta su la serie che era ripartita da 1', () async {
    final p = await nuovi();
    p.giorniDaily = {'2026-12-01': 5, '2026-12-03': 1, '2026-12-04': 2};
    p.ultimaDaily = '2026-12-04';
    p.serieDaily = 2;
    expect(await p.recuperaDaily('2026-12-02', DateTime(2026, 12, 5)), 8);
    expect(p.giorniDaily, {'2026-12-01': 5, '2026-12-02': 6, '2026-12-03': 7, '2026-12-04': 8});
  });

  test('I giorni coperti da uno scudo restano attaccati e la serie non scende', () async {
    final p = await nuovi();
    p.giorniDaily = {'2026-12-01': 5, '2026-12-03': 6};
    p.ultimaDaily = '2026-12-03';
    p.serieDaily = 6;
    expect(await p.recuperaDaily('2026-12-02', DateTime(2026, 12, 4)), 7);
  });
}
