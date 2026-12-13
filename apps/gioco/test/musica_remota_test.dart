import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/musica_remota.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const natale = {'id': 'hidden_winter_magic', 'titolo': 'Hidden Winter Magic', 'url': '/musica/hidden_winter_magic.m4a?v=1',
    'festa': 'natale', 'dal': '2026-12-07T23:00:00.000Z', 'al': '2027-01-06T23:00:00.000Z'};
  const sempre = {'id': 'hidden_magic', 'titolo': 'Hidden Magic', 'url': '/musica/hidden_magic.m4a?v=2'};

  test('i brani di Natale si suonano solo nei loro giorni, anche con un manifesto vecchio', () {
    AspettoRemoto.imposta(musica: [natale, sempre]);
    expect(MusicaRemota.brani(DateTime.utc(2026, 12, 20)).map((b) => b.id), ['hidden_winter_magic', 'hidden_magic']);
    expect(MusicaRemota.brani(DateTime.utc(2027, 1, 6, 22, 59)).length, 2);
    expect(MusicaRemota.brani(DateTime.utc(2027, 1, 6, 23, 0)).map((b) => b.id), ['hidden_magic']);
  });

  test('interruttore admin spento o elenco vuoto: musica dentro l\'app', () {
    AspettoRemoto.imposta(musica: [sempre], regole: {'funzioni.musica_server': false});
    expect(MusicaRemota.brani(), isEmpty);
    AspettoRemoto.imposta();
    expect(MusicaRemota.brani(), isEmpty);
  });

  test('voci strane si scartano e il nome del file segue la versione', () {
    AspettoRemoto.imposta(musica: [sempre, {'id': '../x', 'url': '/a.m4a'}, {'id': 'ok', 'url': 'https://altro.sito/a.m4a'}]);
    final b = MusicaRemota.brani();
    expect(b.map((x) => x.id), ['hidden_magic']);
    expect(b.single.nomeFile, 'hidden_magic_v2.m4a');
  });
}
