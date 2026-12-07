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
}
