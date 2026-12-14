import 'dart:convert';
import 'dart:io';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

// Punteggi di Mira uguali in tutte le 6 lingue (data/affinita/mira-<lingua>.json.gz, 13/12/2026).
const lingue = ['en', 'es', 'pt', 'fr', 'de'];
Map<String, dynamic> leggi(String l) => jsonDecode(utf8.decode(gzip.decode(File('../../data/affinita/mira-$l.json.gz').readAsBytesSync()))) as Map<String, dynamic>;
// da quale parola italiana viene ogni punteggio: file a parte (14/12/2026, fuori dal file che scarica l'app)
Map<String, dynamic> origine(String l) => (jsonDecode(utf8.decode(gzip.decode(File('../../data/affinita/mira-$l.origine.json.gz').readAsBytesSync()))) as Map<String, dynamic>)['origine'] as Map<String, dynamic>;

void main() {
  final it = leggi('it');
  final cat = File('../../apps/gioco/assets/dati/enigmi.json').readAsStringSync();
  final lin = File('../../apps/gioco/assets/dati/enigmi_lingue.json').readAsStringSync();

  test('stessa coppia, stesso numero in tutte le lingue (ogni coppia di ogni lingua)', () {
    var confrontate = 0;
    for (final l in lingue) {
      final f = leggi(l);
      expect(f['versione'], it['versione'], reason: 'una sola versione per le 6 lingue');
      final sol = f['soluzioni'] as Map<String, dynamic>, da = origine(l);
      for (final id in sol.keys) {
        final p = sol[id] as Map<String, dynamic>;
        for (final parola in p.keys) {
          final italiana = (da[id] as Map)[parola];
          if (italiana == '') continue; // giudizio diretto di Mira nella lingua: nessuna parola italiana d'origine (come test/affinita_mira.test.mjs)
          expect(p[parola], (it['soluzioni'][id] as Map)[italiana], reason: '$l $id $parola ← $italiana');
          confrontate++;
        }
      }
    }
    expect(confrontate, greaterThan(0));
  });

  test('il motore usa i punteggi di Mira: cane/guinzaglio uguale in italiano e in tedesco', () {
    const dati = '../../apps/gioco/assets/dati';
    final sit = Sasd.daDati(
      vocabolario: File('$dati/vocabolario.txt').readAsStringSync(),
      vettori: File('$dati/vettori.bin').readAsBytesSync(),
      archivioPercentuali: File('$dati/affinita.bin').readAsBytesSync(),
      motiviAffinita: File('$dati/motivi_affinita.gz').readAsBytesSync(),
      plurali: File('$dati/plurali.json').readAsStringSync(),
    );
    final c = Catalogo.daJson(cat, lingue: lin);
    final e = c.tutti.firstWhere((x) => x.parola == 'cane');
    final prima = sit.valuta(e, 'guinzaglio').percentuale!;
    sit.mira = PunteggiMira.daJson(jsonEncode(it));
    final conMira = sit.valuta(e, 'guinzaglio').percentuale!;
    expect(prima, lessThan(15));
    expect(conMira, ((it['soluzioni'][e.id] as Map)['guinzaglio'] as int) / 100);
    // parola non giudicata: motore di base, al massimo 30%
    expect((it['soluzioni'][e.id] as Map).containsKey('astronave'), isFalse);
    expect(sit.valuta(e, 'astronave').percentuale!, lessThanOrEqualTo(30));

    final sde = Sasd.daDati(
        vocabolario: File('../../data/motore/de/vocabolario.txt').readAsStringSync(),
        vettori: File('../../data/motore/de/vettori.bin').readAsBytesSync());
    c.usaLingua('de');
    final ed = c.perId(e.id)!;
    final de = leggi('de');
    sde.mira = PunteggiMira.daJson(jsonEncode(de));
    final parola = ((origine('de')[e.id] as Map).entries.firstWhere((x) => x.value == 'guinzaglio')).key as String;
    expect(sde.valuta(ed, parola).percentuale, conMira, reason: 'guinzaglio → $parola');
    // nelle altre lingue le parole non giudicate restano al massimo al 30% (oggi i vettori danno anche il 90%)
    final vettori = Sasd.daDati(
        vocabolario: File('../../data/motore/de/vocabolario.txt').readAsStringSync(),
        vettori: File('../../data/motore/de/vettori.bin').readAsBytesSync());
    final b = vettori.valuta(ed, 'tierarzt').percentuale;
    final m = sde.valuta(ed, 'tierarzt').percentuale;
    expect(b, greaterThan(30), reason: 'oggi i vettori danno a tierarzt più del 30%');
    if (!(de['soluzioni'][e.id] as Map).containsKey('tierarzt')) expect(m, lessThanOrEqualTo(30));
    // spento (mira = null) = come prima
    sde.mira = null;
    expect(sde.valuta(ed, parola).percentuale, vettori.valuta(ed, parola).percentuale);
  });

  test('parole nuove (rucola): punteggio di Mira se giudicata, sennò come l\'equivalente; la parola resta quella scritta', () {
    const dati = '../../apps/gioco/assets/dati';
    final sit = Sasd.daDati(
      vocabolario: File('$dati/vocabolario.txt').readAsStringSync(),
      vettori: File('$dati/vettori.bin').readAsBytesSync(),
      archivioPercentuali: File('$dati/affinita.bin').readAsBytesSync(),
      plurali: File('$dati/plurali.json').readAsStringSync(),
    );
    final c = Catalogo.daJson(cat, lingue: lin);
    final e = c.tutti.firstWhere((x) => x.parola == 'cane');
    final altro = c.tutti.firstWhere((x) => x.parola != 'cane');
    expect(sit.conosce('zzrucola'), isFalse);
    expect(sit.valuta(e, 'zzrucola').percentuale, isNull);
    final j = Map<String, dynamic>.from(it);
    j['soluzioni'] = {...(it['soluzioni'] as Map), e.id: {...(it['soluzioni'][e.id] as Map), 'zzrucola': 4321}};
    j['nuove'] = {'zzrucola': 'insalata'};
    sit.mira = PunteggiMira.daJson(jsonEncode(j));
    expect(sit.conosce('zzrucola'), isTrue);
    final a = sit.valuta(e, 'zzrucola');
    expect(a.percentuale, 43.21);
    expect(a.parola, 'zzrucola');
    // enigma dove Mira non l'ha giudicata: stesso numero dell'equivalente
    final b = sit.valuta(altro, 'zzrucola');
    expect(b.percentuale, sit.valuta(altro, 'insalata').percentuale);
    expect(b.parola, 'zzrucola');
  });
}
