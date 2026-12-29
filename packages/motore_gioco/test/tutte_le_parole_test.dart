import 'dart:typed_data';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

/// Tutte le parole (29/12/2026): quelle che conosce solo il server valgono come la parola del gioco più simile.
void main() {
  Sasd motore() => Sasd.daDati(vocabolario: 'gatto\nmicio\ncane\nbicchiere', vettori: Uint8List.fromList([9, 1, 8, 2, 1, 9, 5, 5]));
  final cane = Enigma(id: 'x', parola: 'cane', indizi: const []), gatto = Enigma(id: 'y', parola: 'gatto', indizi: const []);

  test('voto della parola simile, 80 se è la soluzione, 0 senza legami', () {
    final s = motore();
    expect(s.daCercare('gattaro'), isTrue);
    expect(s.daCercare('gatto'), isFalse);
    expect(s.valuta(cane, 'gattaro').percentuale, isNull);
    s.aggiungiDalServer('gattaro', 'gatto');
    s.aggiungiDalServer('abracadabrante', '');
    s.aggiungiDalServer('torre antica', 'cane');
    expect(s.daCercare('gattaro'), isFalse);
    final a = s.valuta(cane, 'Gattaro');
    expect(a.percentuale, s.valuta(cane, 'gatto').percentuale);
    expect((a.parola, a.esatta, a.correttaDa), ('gattaro', false, null));
    expect(s.valuta(gatto, 'gattaro').percentuale, Sasd.pezzoSoluzione);
    expect(s.valuta(cane, 'abracadabrante').percentuale, 0);
    expect(s.valuta(gatto, 'torreantica').parola, 'torre antica');
    expect(s.forma('gattaro'), 'gattaro');
    expect(s.somiglia('gattaro'), 'gatto');
    expect(s.somiglia('gatto'), isNull);
  });

  test('un refuso resta un refuso, una parola vera non viene più cambiata', () {
    final s = motore();
    expect(s.riconosci(cane, 'bicchierw').parola, 'bicchiere');
    s.aggiungiDalServer('bicchierw', 'bicchiere', sospetta: true);
    expect(s.riconosci(cane, 'bicchierw').correttaDa, 'bicchierw');
    expect(s.riconosci(cane, 'bicchieri').parola, isNot('bicchieri'));
    s.aggiungiDalServer('bicchieri', 'bicchiere');
    expect(s.riconosci(cane, 'bicchieri').parola, 'bicchieri');
  });
}
