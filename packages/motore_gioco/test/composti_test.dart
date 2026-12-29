import 'dart:convert';
import 'dart:io';

import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

/// Parole composte (29/12/2026): con lo spazio, attaccate, col trattino, senza accenti, con un refuso.
void main() {
  final cat = File('../../apps/gioco/assets/dati/enigmi.json').readAsStringSync();
  final lin = File('../../apps/gioco/assets/dati/enigmi_lingue.json').readAsStringSync();

  List<String> voci(String l) => ((jsonDecode(File('../../data/composti/$l.json').readAsStringSync()) as Map)['voci'] as List).cast<String>();
  Sasd motore(String l) {
    final d = l == 'it' ? '../../apps/gioco/assets/dati' : '../../data/motore/$l';
    return Sasd.daDati(vocabolario: File('$d/vocabolario.txt').readAsStringSync(), vettori: File('$d/vettori.bin').readAsBytesSync());
  }

  const prove = {
    'it': ('libero professionista', 'libero proffessionista'),
    'en': ('washing machine', 'washing machne'),
    'es': ('dolor de cabeza', 'dolor de cabexa'),
    'pt': ('guarda-chuva', 'guarda chuba'),
    'fr': ('pomme de terre', 'pomme de tere'),
    'de': ('rotes kreuz', 'rotes kreux'),
  };

  for (final l in prove.keys) {
    group(l, () {
      late Sasd s;
      late Enigma e;
      late String voce;
      setUpAll(() {
        s = motore(l);
        final elenco = voci(l);
        s.impostaComposti(elenco);
        expect(s.composti, greaterThan(5000));
        final c = Catalogo.daJson(cat, lingue: lin);
        if (l != 'it') c.usaLingua(l);
        e = c.tutti.firstWhere((x) => x.id == Catalogo.daJson(cat, lingue: lin).tutti.firstWhere((y) => y.parola == 'montagna').id);
        voce = elenco.contains(prove[l]!.$1) ? prove[l]!.$1 : '';
      });

      test('ogni scrittura porta alla stessa voce e allo stesso voto', () {
        expect(voce, isNotEmpty, reason: '${prove[l]!.$1} manca nell\'elenco');
        final voto = s.valuta(e, voce);
        expect(voto.percentuale, isNotNull);
        expect(voto.esatta, isFalse);
        for (final scritta in [voce, voce.toUpperCase(), voce.replaceAll(RegExp('[ -]'), ''), voce.replaceAll(' ', '-'),
            voce.replaceAll('-', ' '), '  $voce ', senzaAccenti(voce)]) {
          final r = s.riconosci(e, scritta);
          expect(r.parola, voce, reason: scritta);
          expect(s.conosce(scritta), isTrue, reason: scritta);
          expect(s.valuta(e, scritta).percentuale, voto.percentuale, reason: scritta);
        }
      });

      test('un refuso trova il composto', () {
        final r = s.riconosci(e, prove[l]!.$2);
        expect([r.parola, ...r.suggerimenti], contains(voce));
      });

      test('due parole qualsiasi non diventano un composto; elenco vuoto = spento', () {
        expect(s.conosce('zzyx qwrk'), isFalse);
        expect(s.riconosci(e, 'zzyx qwrk').parola, isNull);
        s.impostaComposti(const []);
        expect(s.forma(voce) == voce && !(s.mira?.nuove.containsKey(voce) ?? false), isFalse);
      });
    });
  }

  test('soluzione composta: scritta in ogni modo è esatta, il composto che la contiene no', () {
    final c = Catalogo.daJson(cat, lingue: lin);
    final s = motore('it')..impostaComposti([...voci('it'), 'cima della montagna']);
    final m = c.tutti.firstWhere((x) => x.parola == 'montagna');
    final a = s.valuta(m, 'cima della montagna');
    expect(a.esatta, isFalse);
    expect(a.percentuale, greaterThanOrEqualTo(Sasd.pezzoSoluzione));
    for (final e in c.tutti.where((x) => x.parola.contains(' '))) {
      for (final w in [e.parola, e.parola.replaceAll(' ', ''), e.parola.replaceAll(' ', '-')]) {
        expect(s.valuta(e, w).esatta, isTrue, reason: w);
      }
    }
  });

  test('parola del vocabolario scritta staccata', () {
    final c = Catalogo.daJson(cat, lingue: lin);
    final s = motore('it')..impostaComposti(voci('it'));
    final m = c.tutti.firstWhere((x) => x.parola == 'montagna');
    expect(s.riconosci(m, 'porta foglio').parola, 'portafoglio');
    expect(s.valuta(m, 'porta foglio').percentuale, s.valuta(m, 'portafoglio').percentuale);
    expect(s.riconosci(m, 'il mare').parola, isNot('limare'));
  });
}
