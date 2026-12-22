import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/effetti.dart';
import 'package:affinity/servizi/musica_remota.dart';
import 'package:affinity/widget/scena_musica.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Prova extends StatefulWidget {
  const _Prova();
  @override
  State<_Prova> createState() => _ProvaState();
}

class _ProvaState extends State<_Prova> with ScenaMusica<_Prova> {
  @override
  String get scenaMusica => 'detective';
  @override
  Widget build(BuildContext context) => const SizedBox();
}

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

  test('ogni scena suona i suoi brani; senza brani suoi restano quelli generali', () {
    AspettoRemoto.imposta(musica: [
      sempre,
      {'id': 'oltre', 'url': '/musica/oltre.m4a?v=1', 'scene': ['casa', 'solo']},
      {'id': 'luna', 'url': '/musica/luna.m4a?v=1', 'scene': ['solo']},
      {'id': 'gravita', 'url': '/musica/gravita.m4a?v=1', 'scene': ['duello']},
    ]);
    List<String> ids(String? s) => [for (final b in MusicaRemota.perScena(s)) b.id];
    expect(ids(null), ['hidden_magic', 'oltre']);
    expect(ids('duello'), ['gravita']);
    expect(ids('solo'), ['hidden_magic', 'oltre', 'luna']);
    expect(ids('detective'), ['hidden_magic', 'oltre']);
  });

  testWidgets('la scena è della schermata aperta; una partita dentro il duello resta «duello»', (t) async {
    final duello = Object(), partita = Object();
    expect(Effetti.scenaAttuale, isNull);
    Effetti.scena(partita, 'solo');
    expect(Effetti.scenaAttuale, 'solo');
    Effetti.scena(duello, 'duello');
    expect(Effetti.scenaAttuale, 'duello');
    Effetti.scena(duello, 'telepatia');
    expect(Effetti.scenaAttuale, 'telepatia');
    Effetti.scena(duello, null);
    expect(Effetti.scenaAttuale, 'solo');
    Effetti.scena(partita, null);
    expect(Effetti.scenaAttuale, isNull);
    await t.pumpWidget(const _Prova());
    expect(Effetti.scenaAttuale, 'detective');
    await t.pumpWidget(const SizedBox());
    expect(Effetti.scenaAttuale, isNull);
  });

  test('voci strane si scartano e il nome del file segue la versione', () {
    AspettoRemoto.imposta(musica: [sempre, {'id': '../x', 'url': '/a.m4a'}, {'id': 'ok', 'url': 'https://altro.sito/a.m4a'}]);
    final b = MusicaRemota.brani();
    expect(b.map((x) => x.id), ['hidden_magic']);
    expect(b.single.nomeFile, 'hidden_magic_v2.m4a');
  });
}
