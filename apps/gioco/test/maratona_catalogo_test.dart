// flutter test --no-pub --reporter=expanded test/maratona_catalogo_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:affinity/servizi/dati.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';

import 'classica_indizi_test.dart' show preparaGioco;

Map<String, dynamic> leggi(String percorso) =>
    jsonDecode(File(percorso).readAsStringSync()) as Map<String, dynamic>;

Map<String, Enigma> raccolta(Gioco g) {
  final tutti = {
    for (final e in [...g.catalogo.base, ...g.catalogo.extra]) e.id: e
  };
  for (final fonte in ['approvati', 'riservati', 'riservati_admin']) {
    final archivio = leggi('../../eco/testi_$fonte.json');
    for (final voce in archivio.entries) {
      final lingue = voce.value['lingue'];
      final it = lingue['it'];
      final enigma = Enigma.daJson({
        'id': voce.key,
        'parola': voce.value['parola'],
        'forme': it['accettate'],
        'autore': 'aehtra',
        'lingue': lingue,
        ...it as Map<String, dynamic>,
      });
      if (tutti.containsKey(enigma.id)) {
        for (final l in Enigma.lingueGioco) {
          expect(tutti[enigma.id]!.inLingua(l).spiegazioni,
              enigma.inLingua(l).spiegazioni);
        }
      }
      tutti[enigma.id] = enigma;
    }
  }
  return tutti;
}

// Stessi vettori locali usati dall'app. Non contattare il servizio remoto.
Sasd motore(Gioco g, String lingua) {
  if (lingua == 'it') return g.sasd;
  final dir = '../../data/motore/$lingua';
  return Sasd.daDati(
      vocabolario: File('$dir/vocabolario.txt').readAsStringSync(),
      vettori: File('$dir/vettori.bin').readAsBytesSync());
}

// Nel giro esaustivo gli errori hanno un valore fisso. Nei profili si usano
// parole del catalogo filtrate dal motore stesso. Le soluzioni passano
// per Partita.prova senza un verdetto precalcolato.
Partita gioca(Sasd sasd, Enigma e, int n,
    {List<String>? parole,
    Set<String>? senzaValutazione,
    bool resa = false,
    bool daily = false}) {
  final p = Partita(e, sasd, modo: daily ? Modo.daily : Modo.classic);
  expect(p.prova('  ').tipo, TipoEsito.vuoto);
  final richiesti = 1 + n % 5;
  final errori = n % 7;
  var validi = 0;
  for (var i = 0; i < errori; i++) {
    var parola = 'tentativo$i';
    Affinita? esito = Affinita((15 + i * 7).toDouble(), parola);
    if (parole != null) {
      var valutabile = false;
      for (var k = 0; k < parole.length; k++) {
        parola = parole[(n + i + k) % parole.length];
        esito = sasd.valuta(e, parola);
        if (!esito.esatta &&
            esito.percentuale != null &&
            !p.tentativi.any((x) => x.parola == esito!.parola)) {
          valutabile = true;
          break;
        }
      }
      if (!valutabile) {
        // Tutti i diversivi sono senza punteggio. Verifica il comportamento
        // su input sconosciuto e segnala separatamente il dato mancante.
        expect(validi, 0, reason: e.id);
        expect(esito!.percentuale, isNull);
        expect(p.prova(parola).tipo, TipoEsito.sconosciuta);
        expect(p.tentativi, isEmpty);
        expect(e.parola, contains('-'),
            reason: '${e.lingua} ${e.id} ${e.parola}');
        senzaValutazione!.add('${e.id} ${e.parola}');
        break;
      }
    }
    expect(p.prova(parola, valutazione: esito).tipo, TipoEsito.valido);
    expect(p.prova(parola, valutazione: esito).tipo, TipoEsito.ripetuto);
    validi++;
    if (p.indiziUsati < richiesti) p.mostraIndizio();
  }
  while (p.indiziUsati < richiesti) {
    final prima = p.indiziUsati;
    p.mostraIndizio();
    expect(p.indiziUsati, prima + 1);
  }
  if (richiesti == 5 && n.isEven) {
    expect(p.altriExtra, isTrue);
    p.mostraExtra();
    expect(p.extraSvelati, 1);
  }
  final previsione = p.anteprimaPremio();
  if (resa) {
    p.arrenditi();
    expect((p.punti, p.monete, p.stelle), (0, 0, 0));
  } else {
    final parola = n.isEven || e.forme.isEmpty ? e.parola : e.forme.last;
    expect(p.prova(' $parola ').tipo, TipoEsito.risolto,
        reason: '${e.lingua} ${e.id} $parola');
    expect((p.punti, p.monete, p.stelle),
        (previsione.punti, previsione.monete, previsione.stelle));
    expect(p.indiziVisibili, 5);
  }
  expect(p.indiziUsati, richiesti);
  expect(p.prova(e.parola).tipo, TipoEsito.finita);
  p.mostraIndizio();
  p.arrenditi();
  expect(p.risolta, !resa);
  expect(p.tentativi.length, validi + (resa ? 0 : 1));
  return p;
}

Future<Gioco> apri(WidgetTester t) =>
    preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));

void main() {
  testWidgets(
      'Due passaggi per scheda e lingua, incluse le riservate, senza sbloccarle',
      (t) async {
    final g = await apri(t);
    final tutti = raccolta(g);
    expect(tutti.length, greaterThanOrEqualTo(827));
    for (final l in Enigma.lingueGioco) {
      final sasd = motore(g, l);
      var n = 0, varianti = 0;
      final categorie = <String, int>{};
      for (final originale in tutti.values) {
        final e = originale.inLingua(l);
        expect(e.lingua, l, reason: e.id);
        expect(e.indizi.length, 5);
        expect(e.spiegazioni.length, 5);
        expect(e.inLingua('it').indizi, originale.indizi);
        expect(e.inLingua('it').spiegazioni, originale.spiegazioni);
        for (final forma in {e.parola, ...e.forme}) {
          for (final scritta in {
            forma,
            forma.replaceAll('-', ' '),
            forma.replaceAll('-', '')
          }) {
            final prova = Partita(e, sasd);
            expect(prova.prova(scritta).tipo, TipoEsito.risolto,
                reason: '$l ${e.id} $scritta');
            if (forma.contains('-')) {
              expect(prova.tentativi.single.parola, forma,
                  reason: '$l ${e.id} $scritta');
            }
            varianti++;
          }
        }
        if (e.id == 'aehtra-42') {
          for (final errata in ['ho', 'h o', "h'o", 'hò', 'H3O']) {
            expect(
                Partita(e, sasd).prova(errata).tipo, isNot(TipoEsito.risolto),
                reason: '$l $errata');
          }
          expect((await g.valutaEnigma(e, 'H2O')).esatta, isTrue);
        }
        final classe = g.categorie.di(originale);
        expect(g.categorie.di(e), classe);
        expect(g.temaDi(e), g.temaDi(originale));
        if (classe != null)
          categorie.update(classe.$1, (x) => x + 2, ifAbsent: () => 2);
        gioca(sasd, e, n++);
        gioca(sasd, e, n++);
      }
      expect(categorie.keys, unorderedEquals(g.categorie.tassonomia.keys));
      print('CATALOGO $l $n varianti=$varianti ${jsonEncode(categorie)}');
    }
  }, timeout: const Timeout(Duration(minutes: 4)));

  testWidgets('Esauriti gli inediti, ruota le soluzioni più lontane',
      (t) async {
    final g = await apri(t);
    final pr = g.progressi;
    final liberi = g.catalogo.liberi;
    pr.risolti.addAll(liberi.map((e) => e.id));
    final rng = Random(781);
    for (var i = 0; i < 150; i++) {
      final e = g.enigmaPerTe(rnd: rng);
      expect(pr.recenti, isNot(contains(e.id)));
      pr.segnaGiocato(e.id);
    }
    final coppia = liberi.where((e) => g.categorie.di(e) != null).take(2);
    g.catalogoFermi = liberi.map((e) => e.id).toSet()
      ..removeAll(coppia.map((e) => e.id));
    for (final e in coppia) {
      pr.segnaGiocato(e.id);
    }
    expect(g.enigmaPerTe(rnd: rng).id, coppia.first.id);
    g.catalogoFermi.add(coppia.first.id);
    expect(g.enigmaPerTe(rnd: rng).id, coppia.last.id);
  });

  // Banco di prova isolato, senza cambiare il catalogo libero del profilo.
  // Comprende anche le categorie con soli enigmi di altri percorsi.
  testWidgets('Una giornata da 20 per ogni categoria del catalogo completo',
      (t) async {
    final g = await apri(t);
    for (final lingua in Enigma.lingueGioco) {
      final sasd = motore(g, lingua);
      final rng = Random(903);
      final numeri = <String, int>{};
      for (final categoria in g.categorie.tassonomia.keys) {
        final elenco = [
          for (final e in g.catalogo.base)
            if (e.disponibileIn(lingua) &&
                g.categorie.corrisponde(e, categoria, null))
              e.inLingua(lingua),
        ]..shuffle(rng);
        expect(elenco, isNotEmpty, reason: '$lingua $categoria');
        final uscite = <String>{};
        for (var i = 0; i < 20; i++) {
          final e = elenco[i % elenco.length];
          expect(g.categorie.corrisponde(e, categoria, null), isTrue);
          uscite.add(e.id);
          gioca(sasd, e, rng.nextInt(10000), resa: i == 5 || i == 14);
        }
        expect(uscite.length, min(20, elenco.length));
        numeri[categoria] = uscite.length;
      }
      expect(numeri.length, greaterThanOrEqualTo(12));
      print('CATEGORIE $lingua ${jsonEncode(numeri)}');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  for (final l in Enigma.lingueGioco) {
    testWidgets('Categorie e temi stabili in $l', (t) async {
      final g = await apri(t);
      final errori = <String>[];
      for (final e in [...g.catalogo.base, ...g.catalogo.extra]) {
        final localizzato = e.inLingua(l);
        if (g.categorie.di(e) != g.categorie.di(localizzato))
          errori.add('categoria ${e.id}');
        if (g.temaDi(e) != g.temaDi(localizzato)) errori.add('tema ${e.id}');
      }
      print(
          'MAPPATURA $l categorie=${errori.where((x) => x.startsWith("categoria")).length} temi=${errori.where((x) => x.startsWith("tema")).length}');
      expect(errori.length, 0, reason: errori.take(4).join(', '));
    });

    for (final percorso in ['Categorie', 'PerTe', 'ConApprovati']) {
      final filtri = percorso == 'Categorie';
      final esteso = percorso == 'ConApprovati';
      testWidgets('Profilo $l $percorso · 30 giornate da 20 partite',
          (t) async {
        final g = await apri(t);
        // Scenario ipotetico. Le schede approvate locali passano attraverso
        // i filtri dell'app. Nessun dato riservato entra nella selezione.
        if (esteso) {
          final tutti = raccolta(g);
          final ids = leggi('../../eco/testi_approvati.json').keys;
          g.catalogo.sostituisciAehtra(ids.map((id) => tutti[id]!));
        }
        g.catalogo.usaLingua(l);
        if (esteso) expect(g.catalogo.aehtra, isNotEmpty);
        final pr = g.progressi;
        final sasd = motore(g, l);
        final parole = [
          for (final e in g.catalogo.liberi)
            if (sasd.conosce(e.parola)) e.parola
        ];
        expect(parole.length, greaterThan(10));
        final rng = Random(26025);
        final conteggi = <String, int>{};
        final mancanti = <String>{};
        final scelte = g.categorie.tassonomia.keys
            .where((c) => g.quantiIn(c).$1 > 0)
            .toList();
        final previste = {
          for (final originale in g.catalogo.liberi)
            if (g.categorie.di(originale.inLingua('it')) case (final c, _)) c,
        };
        expect(scelte, unorderedEquals(previste));
        for (final c in g.categorie.tassonomia.keys) {
          final attese = g.catalogo.liberi
              .where((e) => g.categorie.corrisponde(e.inLingua('it'), c, null))
              .length;
          expect(g.quantiIn(c), (attese, attese), reason: '$l $c');
        }
        expect(scelte.length, greaterThanOrEqualTo(10));
        var v = 0, bis = 0, ripetizioni = 0, extra = 0, progressivo = 0;
        final diario = <int>[];
        final tuttiVisti = <String>{};
        final ripetuti = <int>[];
        String? ultimo;
        for (var d = 0; d < 30; d++) {
          final vistiIeri = tuttiVisti.length;
          final bisIeri = bis;
          final giorno = DateTime.utc(2027, 1, 1 + d);
          for (var i = 0; i < 20; i++) {
            final giornaliera = i == 0;
            final categoria =
                giornaliera ? 'Daily' : scelte[progressivo++ % scelte.length];
            final e = giornaliera
                ? g.catalogo.daily(giorno)
                : g.enigmaPerTe(rnd: rng, categoria: filtri ? categoria : null);
            expect(e.lingua, l);
            tuttiVisti.add(e.id);
            if (!giornaliera && filtri) {
              expect(g.categorie.corrisponde(e, categoria, null), isTrue);
              if (g.quantiIn(categoria).$2 > 0)
                expect(pr.risolti.contains(e.id), isFalse);
            }
            if (!giornaliera &&
                !filtri &&
                g.catalogo.liberi.any((x) => !pr.risolti.contains(x.id))) {
              expect(pr.risolti.contains(e.id), isFalse);
            }
            final gruppo =
                giornaliera ? 'Daily' : g.categorie.di(e)?.$1 ?? 'Varie';
            conteggi.update(gruppo, (x) => x + 1, ifAbsent: () => 1);
            if (e.id == ultimo) {
              ripetizioni++;
              print('BIS $l $percorso giorno=${d + 1} partita=${i + 1} '
                  'gruppo=$gruppo id=${e.id} '
                  'risolto=${pr.risolti.contains(e.id)} '
                  'rimasti=${g.catalogo.liberi.where((x) => !pr.risolti.contains(x.id)).length}');
            }
            ultimo = e.id;
            final prima = pr.risolti.contains(e.id);
            final p = gioca(sasd, e, rng.nextInt(10000),
                // I testi approvati non includono i vettori del server.
                parole: esteso ? null : parole,
                senzaValutazione: mancanti,
                resa: rng.nextInt(6) == 0,
                daily: giornaliera);
            if (p.risolta) v++;
            if (prima) bis++;
            extra += p.extraSvelati;
            pr.segnaGiocato(e.id);
            final esito =
                await pr.registra(p, tema: g.temaDi(e), oggiDaily: giorno);
            if (prima || !p.risolta)
              expect((esito.esperienza, esito.monete), (0, 0));
            expect(pr.risolti.contains(e.id), prima || p.risolta);
            expect(pr.recenti.length, lessThanOrEqualTo(60));
            expect(pr.ripasso.length, lessThanOrEqualTo(30));
          }
          diario.add(tuttiVisti.length - vistiIeri);
          ripetuti.add(bis - bisIeri);
          final salvato = Progressi(g.prefs);
          expect(salvato.partite, (d + 1) * 20);
          expect(salvato.vittorie, v);
          expect(salvato.risolti, pr.risolti);
          expect(salvato.punti, pr.punti);
          expect(salvato.monete, pr.monete);
          expect(salvato.recenti, pr.recenti);
          expect(salvato.giorniDaily, pr.giorniDaily);
        }
        if (filtri) {
          expect(conteggi.values.every((n) => n > 1), isTrue);
        }
        expect(
            mancanti.difference({
              if (l == 'fr') 'gen-480f5d67680a3d42bda4 arc-en-ciel',
              if (l == 'pt') 'gen-480f5d67680a3d42bda4 arco-íris',
              if (l == 'pt') 'gen-945edf02479e62f503aa guarda-chuva',
            }),
            isEmpty,
            reason: 'Nuove parole senza percentuale in $l');
        expect(conteggi['Daily'], 30);
        expect(pr.risolti.length, greaterThanOrEqualTo(100));
        print('PROFILO $l ${jsonEncode({
              "percorso": percorso,
              "disponibili": g.catalogo.liberi.length,
              "maiVisti": diario,
              "ripetuti": ripetuti,
              "senzaPercentuale": mancanti.toList(),
              "vinte": v,
              "giaRisolti": bis,
              "consecutivi": ripetizioni,
              "extra": extra,
              "distinti": pr.risolti.length,
              "categorie": conteggi
            })}');
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }
}
