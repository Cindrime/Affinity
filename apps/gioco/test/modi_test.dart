import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/modi.dart';
import 'package:affinity/servizi/svela_dati.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Allenamento: progressi per tema salvati e riletti, con la percentuale di partenza', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final p = Progressi(prefs)..perTema = {'Geografia': [10, 4, 30]};
    final m = Modi(p);
    await m.registraAllenamento('Geografia', trovata: true, indizi: 2);
    await m.registraAllenamento('Geografia', trovata: false, indizi: 5);
    await m.registraAllenamento('Geografia', trovata: true, indizi: 1);
    final s = Modi(Progressi(prefs)).allenamenti['Geografia']!;
    expect(s.partite, 3);
    expect(s.trovate, 2);
    expect(s.percentuale, 67);
    expect(s.inizio, 40);
  });

  test('Lampo: il record sale solo con una sessione migliore', () async {
    SharedPreferences.setMockInitialValues({});
    final m = Modi(Progressi(await SharedPreferences.getInstance()));
    expect(await m.fineSessioneLampo(50), isTrue);
    expect(await m.fineSessioneLampo(40), isFalse);
    expect(m.recordLampo, 50);
    expect(m.sessioniLampo, 2);
  });

  test('Infinito: premio con tetto giornaliero e temi recenti senza doppioni', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Progressi(await SharedPreferences.getInstance());
    final m = Modi(p), prima = p.monete;
    var tot = 0;
    for (var i = 0; i < 15; i++) {
      tot += await m.premiaInfinito();
    }
    expect(tot, Modi.tettoInfinito);
    expect(p.monete, prima + Modi.tettoInfinito);
    await m.ricordaTemaInfinito('Il mare');
    await m.ricordaTemaInfinito('Lo spazio');
    await m.ricordaTemaInfinito('il mare');
    expect(m.temiInfinito, ['il mare', 'Lo spazio']);
  });

  test('Avventura: forziere una volta sola e boss che tiene le stelle migliori', () async {
    SharedPreferences.setMockInitialValues({});
    final m = Modi(Progressi(await SharedPreferences.getInstance()));
    await m.apriForziere('Mare');
    await m.apriForziere('Mare');
    expect(m.forzieriAperti, {'Mare'});
    await m.salvaBoss('Mare', 2);
    await m.salvaBoss('Mare', 1);
    expect(m.stelleBoss('Mare'), 2);
  });

  test('Minigioco del giorno: cambia ogni giorno e li fa girare tutti', () {
    final visti = {for (var i = 0; i < 6; i++) MinigiocoDelGiorno.di(DateTime(2026, 12, 1 + i))};
    expect(visti, MinigiocoDelGiorno.giochi.toSet());
    expect(MinigiocoDelGiorno.moltiplicatore(MinigiocoDelGiorno.oggi), 2);
  });

  test('Svela: ogni indovinello ha 3 righe e non contiene la parola', () {
    for (final e in indovinelliSvela.entries) {
      expect(e.value.length, 3, reason: e.key);
      for (final r in e.value) {
        expect(r.toLowerCase().contains(e.key), isFalse, reason: '${e.key}: $r');
      }
    }
    expect(righeVisibili(0), 1);
    expect(righeVisibili(4), 2);
    expect(righeVisibili(9), 3);
    expect(bonusIndovinello(2), 20);
    expect(bonusIndovinello(8), 0);
  });
}
