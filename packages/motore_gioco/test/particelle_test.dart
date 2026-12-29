import 'dart:convert';
import 'dart:io';

import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

/// «to whisper» (29/12/2026): articoli, apostrofi, particelle e trattini davanti e dentro OGNI soluzione del gioco,
/// nelle 6 lingue. Le stesse prove sul server: test/particelle.test.mjs.
const davanti = {
  'it': ['il ', 'lo ', 'la ', 'i ', 'gli ', 'le ', 'un ', 'uno ', 'una ', "l'", "un'", 'l’', "l' "],
  'en': ['to ', 'the ', 'a ', 'an '],
  'es': ['el ', 'la ', 'los ', 'las ', 'un ', 'una ', 'se '],
  'pt': ['o ', 'a ', 'os ', 'as ', 'um ', 'uma ', 'se '],
  'fr': ['le ', 'la ', 'les ', 'un ', 'une ', 'des ', 'se ', "l'", "s'", 'l’'],
  'de': ['der ', 'die ', 'das ', 'ein ', 'eine ', 'zu ', 'sich '],
};

void main() {
  final cat = File('../../apps/gioco/assets/dati/enigmi.json').readAsStringSync();
  final lin = File('../../apps/gioco/assets/dati/enigmi_lingue.json').readAsStringSync();
  Sasd motore(String l) {
    final d = l == 'it' ? '../../apps/gioco/assets/dati' : '../../data/motore/$l';
    return Sasd.daDati(vocabolario: File('$d/vocabolario.txt').readAsStringSync(), vettori: File('$d/vettori.bin').readAsBytesSync())
      ..lingua = l
      ..impostaComposti(((jsonDecode(File('../../data/composti/$l.json').readAsStringSync()) as Map)['voci'] as List).cast<String>());
  }

  for (final l in davanti.keys) {
    test('$l: ogni soluzione, in ogni scrittura', () {
      final s = motore(l);
      final c = Catalogo.daJson(cat, lingue: lin);
      if (l != 'it') c.usaLingua(l);
      final enigmi = [for (final e in c.tutti) (e, e.parola)];
      // anche gli enigmi importati (in «Da approvare» o approvati), con tutte le loro risposte
      for (final f in Directory('../../strumenti/mira_import/enigmi').listSync().whereType<File>().where((f) => f.path.contains('2026-12-2'))) {
        final j = jsonDecode(f.readAsStringSync());
        final lista = j is List ? j : (j as Map).values.whereType<List>().first;
        for (final x in lista.whereType<Map>()) {
          final v = (x['lingue'] as Map?)?[l] as Map?;
          final r = (v?['accettate'] as List?)?.cast<String>();
          if (r == null || r.isEmpty) continue;
          final e = Enigma(id: 'prova-${x['parola']}', parola: r.first, indizi: const ['a', 'b', 'c', 'd', 'e'], forme: r, lingua: l);
          for (final p in r) {
            enigmi.add((e, p));
          }
        }
      }
      var casi = 0;
      final rotti = <String>[];
      for (final (e, p) in enigmi) {
        for (final t in {
          p, p.toUpperCase(), ' $p ',
          for (final d in davanti[l]!) '$d$p',
          for (final d in davanti[l]!) '${d.toUpperCase()}${p.replaceAll(' ', '-')}',
          if (p.contains(RegExp("[ '-]"))) ...[p.replaceAll(' ', ''), p.replaceAll(' ', '-'), p.replaceAll('-', ' '), p.replaceAll('-', ''), p.replaceAll("'", '’')],
        }) {
          casi++;
          if (!s.riconosci(e, t).esatta) rotti.add('$t ($p)');
        }
      }
      print('$l: ${enigmi.length} soluzioni e forme, $casi scritture, ${rotti.length} non riconosciute ${rotti.take(25).toList()}');
      expect(enigmi.length, greaterThan(1000));
      expect(rotti, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('$l: i composti dell\'elenco, con spazio, trattino e attaccati, e i tentativi con la particella', () {
      final s = motore(l);
      final voci = ((jsonDecode(File('../../data/composti/$l.json').readAsStringSync()) as Map)['voci'] as List).cast<String>();
      final rotti = <String>[];
      var casi = 0;
      for (final v in voci) {
        for (final t in {v, v.replaceAll(' ', '-'), v.replaceAll('-', ' '), v.replaceAll(RegExp("[ '-]"), ''), senzaAccenti(v)}) {
          casi++;
          if (s.forma(t) != v && s.forma(t) == null) rotti.add(t);
        }
      }
      // parole del vocabolario usate come tentativi: la particella non cambia la parola
      final parole = File(l == 'it' ? '../../apps/gioco/assets/dati/vocabolario.txt' : '../../data/motore/$l/vocabolario.txt').readAsLinesSync();
      for (final p in parole.take(20000).where((p) => p.length > 3)) {
        for (final d in davanti[l]!) {
          casi++;
          if (s.forma('$d$p') == null) rotti.add('$d$p');
        }
      }
      print('$l: $casi scritture di tentativi, ${rotti.length} non riconosciute ${rotti.take(25).toList()}');
      expect(rotti, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 3)));
  }

  test('«to whisper» vale «whisper», col refuso, come tentativo e come soluzione; «give up» vale «give»', () {
    final s = motore('en');
    Enigma e(String p) => Enigma(id: 'prova', parola: p, indizi: const ['a', 'b', 'c', 'd', 'e'], forme: [p], lingua: 'en');
    expect(s.valuta(e('whisper'), 'to whisper').esatta, isTrue);
    expect(s.valuta(e('to whisper'), 'whisper').esatta, isTrue);
    expect(s.valuta(e('whisper'), 'to whsper').esatta, isTrue);
    expect(s.valuta(e('mountain'), 'to whisper').percentuale, s.valuta(e('mountain'), 'whisper').percentuale);
    for (final v in ['give up', 'gave up', 'to give up', 'look after', 'wake up', 'throw away', 'fall in love']) {
      expect(s.valuta(e('mountain'), v).percentuale, isNotNull, reason: v);
    }
    expect(s.valuta(e('mountain'), 'mountain whisper').percentuale, isNull);
    final it = motore('it');
    final papa = Enigma(id: 'prova', parola: 'papà', indizi: const ['a', 'b', 'c', 'd', 'e'], forme: const ['papà']);
    expect(it.valuta(papa, 'il papà').esatta, isTrue);
    final fr = motore('fr'), de = motore('de'), pt = motore('pt');
    Enigma x(String p, String l) => Enigma(id: 'prova', parola: p, indizi: const ['a', 'b', 'c', 'd', 'e'], forme: [p], lingua: l);
    expect(fr.valuta(x('laver', 'fr'), 'se laver').esatta, isTrue);
    expect(fr.valuta(x('habiller', 'fr'), 's’habiller').esatta, isTrue);
    expect(de.valuta(x('waschen', 'de'), 'sich waschen').esatta, isTrue);
    expect(de.valuta(x('flüstern', 'de'), 'zu flustern').esatta, isTrue);
    expect(pt.valuta(x('lavar', 'pt'), 'lavar-se').esatta, isTrue);
  });

  test('nome e cognome, e ogni risposta di più parole: anche fuori dall\'elenco dei composti', () {
    for (final l in davanti.keys) {
      final s = motore(l);
      for (final n in ['Lionel Messi', 'Cristiano Ronaldo', 'Diego Armando Maradona', "Shaquille O'Neal", 'Jean-Paul Sartre', 'J.R.R. Tolkien',
          'Zlatan Ibrahimović', 'Søren Kierkegaard', 'Leonardo da Vinci', 'Pelé', 'Beyoncé Knowles', 'Björn Borg', 'Gabriel García Márquez']) {
        final e = Enigma(id: 'prova', parola: n, indizi: const ['a', 'b', 'c', 'd', 'e'], forme: [n], lingua: l);
        for (final t in [n, n.toUpperCase(), n.replaceAll('.', ''), n.replaceAll(RegExp("[ .'-]"), ''), n.replaceAll(' ', '-'), n.replaceAll('-', ' '),
            senzaAccenti(normalizza(n))]) {
          expect(s.valuta(e, t).esatta, isTrue, reason: '$l $t');
        }
      }
      final m = Enigma(id: 'prova', parola: 'Lionel Messi', indizi: const ['a', 'b', 'c', 'd', 'e'], forme: const ['Lionel Messi'], lingua: l);
      for (final t in ['lionel mesi', 'lionl messi', 'lionelmesi']) {
        expect(s.valuta(m, t).esatta, isTrue, reason: '$l $t');
      }
      expect(s.valuta(m, 'cristiano ronaldo').esatta, isFalse);
    }
  });
}
