import 'dart:math';

import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/modi.dart';
import 'package:affinity/servizi/ritmo_avventura.dart';
import 'package:affinity/servizi/rotazione_mini.dart';
import 'package:affinity/servizi/svela_dati.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';

import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  test('Ponte · stessa coppia e stesso filtro con distanze asimmetriche', () {
    final rnd = Random(4891);
    var chiamatePrima = 0, chiamateDopo = 0;
    for (var i = 0; i < 1000; i++) {
      final ordine = List.generate(24, (j) => 'w$j')..shuffle(rnd);
      final viste = ordine.take(i % 9).toSet();
      final tabella = {
        for (final a in ordine)
          a: {
            for (final b in ordine) b: rnd.nextInt(32).toDouble(),
          },
      };
      (String, String)? riferimento() {
        final calcolate = <String>{};
        Map<String, double> riga(String a) {
          if (calcolate.add(a)) chiamatePrima += ordine.length;
          return tabella[a]!;
        }

        for (final a in ordine) {
          if (viste.contains(a)) continue;
          final ra = riga(a);
          final ponti = ordine.where((w) => w != a && ra[w]! >= 25).toList();
          if (ponti.isEmpty) continue;
          for (final b in ordine) {
            if (b == a || viste.contains(b) || ra[b]! >= 25) continue;
            final rb = riga(b);
            if (rb[a]! >= 25) continue;
            if (ponti.any((w) => w != b && rb[w]! >= 25)) return (a, b);
          }
        }
        return null;
      }

      final memoria = MemoriaPonte()..prepara(ordine, tabella);
      double valuta(String a, String b) {
        chiamateDopo++;
        return tabella[a]![b]!;
      }

      final coppia = coppiaConPonte(
          ordine, viste, (a, b) => memoria.collegati(a, b, valuta));
      expect(coppia, riferimento());
    }
    print(
        'Ponte · valutazioni in 1000 estrazioni sintetiche con cache inizialmente vuota: $chiamatePrima → $chiamateDopo');
    expect(chiamateDopo, lessThan(chiamatePrima));
    expect(coppiaConPonte(['a', 'b', 'c'], {}, (_, __) => false), isNull);
  });

  test('Ponte · 50 partite consecutive, stesse coppie e memoria limitata', () {
    final rnd = Random(4891);
    final parole = List.generate(110, (i) => 'p$i');
    final tabella = {
      for (final a in parole)
        a: {for (final b in parole) b: rnd.nextInt(28).toDouble()}
    };
    final rotazione = RotazioneMini.di(Object(), 'demo', 'it');
    final viste = <String>{};
    final memoria = MemoriaPonte();
    var prima = 0, dopo = 0;
    final cache = <String>{};
    for (var i = 1; i <= 250; i++) {
      if ((i - 1) % 5 == 0) viste.clear();
      final ordine = rotazione.ordine(SerieMini.ponte, parole, rnd);
      (String, String)? originale() {
        Map<String, double> riga(String a) {
          if (cache.add(a)) prima += parole.length;
          return tabella[a]!;
        }

        for (final a in ordine.where((x) => !viste.contains(x)).take(30)) {
          final ra = riga(a);
          final ponti = ordine.where((w) => w != a && ra[w]! >= 25).toList();
          if (ponti.isEmpty) continue;
          for (final b in ordine) {
            if (b == a || viste.contains(b) || ra[b]! >= 25) continue;
            final rb = riga(b);
            if (rb[a]! >= 25) continue;
            if (ponti.any((w) => w != b && rb[w]! >= 25)) return (a, b);
          }
        }
        return null;
      }

      memoria.prepara(ordine, tabella);
      double valuta(String a, String b) {
        dopo++;
        return tabella[a]![b]!;
      }

      final c = coppiaConPonte(
          ordine, viste, (a, b) => memoria.collegati(a, b, valuta));
      expect(c, originale());
      if (c != null) {
        rotazione
          ..mostra(SerieMini.ponte, c.$1)
          ..mostra(SerieMini.ponte, c.$2);
        viste.addAll([c.$1, c.$2]);
      }
    }

    print(
        'Ponte · valutazioni in 50 partite consecutive di 5 manche, 110 parole sintetiche: $prima → $dopo');
    expect(dopo, lessThan(prima));
    memoria.prepara(['a', 'b'], tabella);
    expect(memoria.collegati('a', 'b', (_, __) => 25), isTrue);
    memoria.prepara(['a', 'c'], tabella);
    expect(memoria.collegati('a', 'c', (_, __) => 5), isFalse);
    memoria.prepara(['a', 'c'], Object());
    expect(memoria.collegati('a', 'c', (_, __) => 30), isTrue);
    memoria.prepara(List.generate(257, (i) => '$i'), tabella);
    expect(memoria.collegati('0', '1', (_, __) => 5), isFalse);
    expect(memoria.collegati('0', '1', (_, __) => 25), isTrue);
  });
  test('Nuovi percorsi · dieci tappe, due pause, boss distinto se possibile',
      () {
    final rnd = Random(4891);
    for (var n = 10; n <= 200; n++) {
      final tutti = List.generate(
          n, (i) => Enigma(id: 'e$i', parola: 'a', indizi: const []))
        ..shuffle(rnd);
      int rango(String id) => int.parse(id.substring(1));
      double peso(Enigma e) => rango(e.id).toDouble();
      final tappe = tappeNuove(tutti, peso);
      expect(tappe.toSet(), hasLength(10));
      expect(tappeNuove(tutti.reversed, peso), tappe);
      final v = tappe.map(rango).toList();
      expect(v.first, 0);
      expect(v.last, n == 10 ? 9 : n - 2);
      expect([
        for (var i = 1; i < 10; i++)
          if (v[i] < v[i - 1]) i + 1
      ], [
        4,
        7
      ]);
    }
  });

  testWidgets('Percorsi inclusi · tappe, stelle, lingua e curva effettiva',
      (t) async {
    final g = await preparaGioco(t);
    final mondi = mondiAvventura(g);
    expect(mondi, isNotEmpty);
    for (final m in mondi) {
      final disponibili = g.catalogo.liberi
          .where((e) =>
              temaDelCatalogo(g, e) == m.tema &&
              !e.parolaItaliana.contains(' '))
          .toList();
      double peso(Enigma e) => Progressi.valoreDifficolta(g.difficoltaDi(e));
      disponibili.sort((a, b) {
        final d = peso(a).compareTo(peso(b));
        return d == 0 ? a.id.compareTo(b.id) : d;
      });
      String profilo(Iterable<Enigma> v) => v
          .map((e) => '${g.difficoltaDi(e)}(${e.parolaItaliana.runes.length})')
          .join(' ');
      print(
          '${m.tema} · ${disponibili.length} · prima ${profilo(disponibili.take(10))} · dopo ${profilo(m.livelli)}');
      expect(m.tappe.toSet(), hasLength(10));
      if (disponibili.length > 10)
        expect(m.tappe, isNot(contains(bossDi(g, m).id)));
      expect(peso(m.livelli.first), lessThanOrEqualTo(peso(m.livelli.last)));
    }
    final primo = mondi.first;
    final ereditate = primo.tappe.reversed.toList();
    Modi(g.progressi).ricordaMondi({primo.tema: ereditate}, {primo.tema});
    g.progressi.avventura[ereditate.first] = 3;
    for (final l in ['it', 'fr', 'pt', 'de', 'es', 'en']) {
      g.catalogo.usaLingua(l);
      final attuale = mondiAvventura(g).firstWhere((m) => m.tema == primo.tema);
      expect(attuale.tappe, ereditate);
      expect(g.progressi.avventura[attuale.tappe.first], 3);
    }
  });

  test(
      'Rotazione · sessioni separate, scelta annullata e riserva con poco catalogo',
      () {
    final gioco = Object(), rnd = Random(87);
    final r = RotazioneMini.di(gioco, 'uno', 'it');
    final disponibili = ['A', 'A', 'B'];
    expect(r.ordine(SerieMini.intruso, disponibili, rnd).toSet(), {'A', 'B'});
    for (final voce in ['A', 'B', 'A', 'B']) {
      r.mostra(SerieMini.intruso, voce);
      expect(r.ordine(SerieMini.intruso, disponibili, rnd).first, isNot(voce));
      expect(r.ordine(SerieMini.intruso, [voce], rnd), [voce]);
    }
    expect(RotazioneMini.di(gioco, 'uno', 'it'), same(r));
    expect(RotazioneMini.di(gioco, 'uno', 'fr'), isNot(same(r)));
    expect(RotazioneMini.di(gioco, 'due', 'it'), isNot(same(r)));
  });

  testWidgets(
      'Mille partite di Intruso e mille di Svela con il catalogo locale',
      (t) async {
    final g = await preparaGioco(t);
    final temi = <String, Set<String>>{};
    final viste = <String>{};
    for (final e in g.catalogo.liberi) {
      final tema = temaDelCatalogo(g, e);
      if (tema == null ||
          tema == 'Varie' ||
          e.parola.contains(' ') ||
          !(g.sasd.percentuali?.contiene(e.parola) ??
              g.sasd.conosce(e.parola)) ||
          !viste.add(e.parola)) continue;
      (temi[tema] ??= {}).add(e.parola);
    }
    final disponibili = temi.keys.where((k) => temi[k]!.length >= 4).toList();
    final immagini = immaginiSvela.keys
        .where((w) => g.sasd.conosce(rispostaSvela(w, 'it')))
        .toList();
    expect(disponibili.length, greaterThanOrEqualTo(10));
    expect(immagini.length, greaterThanOrEqualTo(10));
    final r = RotazioneMini.di(g, 'test', 'it');
    final prima = Random(4891), dopo = Random(4891);
    var temiPrima = 0, temiDopo = 0, fotoPrima = 0, fotoDopo = 0;
    var a = <String>{}, b = <String>{};
    for (var i = 0; i < 1000; i++) {
      final vecchi = <String>{}, nuovi = <String>{};
      for (var k = 0; k < 10; k++) {
        vecchi.add(disponibili[prima.nextInt(disponibili.length)]);
        final tema = r.ordine(SerieMini.intruso, disponibili, dopo).first;
        nuovi.add(tema);
        r.mostra(SerieMini.intruso, tema);
      }
      if (vecchi.length < 10) temiPrima++;
      if (nuovi.length < 10) temiDopo++;
      final fotoA = ([...immagini]..shuffle(prima)).take(5).toSet();
      final fotoB = r.ordine(SerieMini.svela, immagini, dopo).take(5).toSet();
      for (final x in fotoB) {
        r.mostra(SerieMini.svela, x);
      }
      if (a.intersection(fotoA).isNotEmpty) fotoPrima++;
      if (b.intersection(fotoB).isNotEmpty) fotoDopo++;
      a = fotoA;
      b = fotoB;
    }
    print(
        'Intruso (${disponibili.length} temi), partite con tema ripetuto /1000: $temiPrima → $temiDopo. Svela (${immagini.length} immagini), rivincite con immagine ripetuta /999: $fotoPrima → $fotoDopo.');
    expect(temiPrima, greaterThan(0));
    expect(temiDopo, 0);
    expect(fotoPrima, greaterThan(0));
    expect(fotoDopo, 0);
  });
}
