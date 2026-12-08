import 'package:affinity/servizi/recensione.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('chiede la recensione dal terzo Daily vinto, una volta per versione', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var chieste = 0;
    Recensione.chiediPerProva = () async => chieste++;
    expect(await Recensione.dailyVinto(prefs: prefs, versione: '1.26.2'), isFalse);
    expect(await Recensione.dailyVinto(prefs: prefs, versione: '1.26.2'), isFalse);
    expect(await Recensione.dailyVinto(prefs: prefs, versione: '1.26.2'), isTrue);
    expect(await Recensione.dailyVinto(prefs: prefs, versione: '1.26.2'), isFalse);
    expect(chieste, 1);
    // versione nuova: si può chiedere di nuovo (Apple decide comunque se mostrarla)
    expect(await Recensione.dailyVinto(prefs: prefs, versione: '1.27.0'), isTrue);
    expect(chieste, 2);
    Recensione.chiediPerProva = null;
  });

  test('mai prima della quinta partita; con una serie di 3 giorni basta un Daily vinto', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var chieste = 0;
    Recensione.chiediPerProva = () async => chieste++;
    // serie lunga ma solo 4 partite: niente
    expect(await Recensione.dailyVinto(prefs: prefs, versione: '1.27.0', partite: 4, serie: 5), isFalse);
    // quinta partita, primo... secondo Daily vinto, serie di 3 giorni: momento felice
    expect(await Recensione.dailyVinto(prefs: prefs, versione: '1.27.0', partite: 5, serie: 3), isTrue);
    expect(chieste, 1);
    Recensione.chiediPerProva = null;
  });
}
