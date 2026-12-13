import 'dart:convert';
import 'dart:io';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

void main() {
  final json = jsonDecode(File('../../apps/gioco/assets/dati/coach_frasi.json').readAsStringSync()) as Map<String, dynamic>;
  final cat = CatalogoCoach.da(json);
  Coach coach({String lingua = 'it', String? scelto, TonoLoki tono = TonoLoki.deciso, Map<String, String>? usate}) =>
      Coach(catalogo: cat, lingua: lingua, scelto: scelto, tono: tono, usate: usate, oggi: '2026-12-13');

  group('catalogo delle frasi', () {
    test('ogni frase ha le 6 lingue e gli stessi segnaposto', () {
      final segnaposto = RegExp(r'\{\w+\}');
      for (final x in cat.tutte) {
        final it = segnaposto.allMatches(x.frase['it']!).map((m) => m[0]).toSet();
        for (final l in ['en', 'es', 'pt', 'fr', 'de']) {
          expect(x.frase[l], isNotNull, reason: '${x.situazione} ${x.coach} $l');
          expect(segnaposto.allMatches(x.frase[l]!).map((m) => m[0]).toSet(), it, reason: '${x.situazione} ${x.coach} $l');
        }
      }
    });

    test('ogni situazione del motore ha frasi, Loki ha i tre toni', () {
      for (final s in [...SituazioneCoach.apertura, ...SituazioneCoach.finale, SituazioneCoach.campo]) {
        expect(cat.coach(s), isNotEmpty, reason: s);
        if (cat.coach(s).contains('loki')) {
          for (final t in TonoLoki.values) {
            expect(cat.frasi(s, 'loki', t), isNotEmpty, reason: '$s ${t.name}');
          }
        }
      }
    });

    test('frasi neutre: niente aggettivi al maschile o al femminile rivolti al giocatore', () {
      // parole italiane che tradirebbero il genere di chi gioca (Andrei: il gioco non conosce il genere)
      final vietate = RegExp(r"\b(arrivat[oa]|tornat[oa]|bravo|brava|pront[oa]|stanc[oa]|vicin[oa]|bentornat[oa]|benvenut[oiea]|sicur[oa]|tranquill[io]|concentrat[oa]|addormentat[oa])\b",
          caseSensitive: false);
      for (final x in cat.tutte) {
        expect(vietate.hasMatch(x.frase['it']!), isFalse, reason: x.frase['it']);
      }
    });
  });

  group('apertura per momento', () {
    test('prima partita: parla Nova (automatico)', () {
      final f = coach().apertura(const ProfiloCoach())!;
      expect(f.situazione, SituazioneCoach.primo);
      expect(f.chi.id, 'nova');
    });

    test('ritorno dopo 5 giorni, con la parola trovata l\'ultima volta', () {
      final p = const ProfiloCoach(partite: 20, risolti: 15, giorniDaUltima: 5, ultimaTrovata: 'faro');
      final f = coach(scelto: 'atlas').apertura(p)!;
      expect(f.situazione, SituazioneCoach.ritorno);
      expect(f.chi.id, 'atlas');
      expect(f.frase, contains('5'));
    });

    test('nel suo campo parla lo specialista, anche se il giocatore ha scelto un altro coach', () {
      final p = const ProfiloCoach(partite: 20, risolti: 15, tema: 'Sport', temaDebole: true, statTema: StatTema(6, 2, 2.5));
      final f = coach(scelto: 'nova').apertura(p, specialista: Personaggio.loki)!;
      expect(f.situazione, SituazioneCoach.temaDebole);
      expect(f.chi.id, 'loki');
      expect(f.frase, contains('Sport'));
    });

    test('il tono di Loki cambia la frase', () {
      final p = const ProfiloCoach(partite: 20, risolti: 15, giorniDaUltima: 4);
      final a = coach(scelto: 'loki', tono: TonoLoki.scherzoso).apertura(p)!.frase;
      final b = coach(scelto: 'loki', tono: TonoLoki.aggressivo).apertura(p)!.frase;
      expect(a, isNot(b));
      expect(cat.frasi(SituazioneCoach.ritorno, 'loki', TonoLoki.aggressivo).map((f) => f['it']!.replaceAll('{giorni}', '4')), contains(b));
    });

    test('predefinito di Loki per fascia d\'età: minori più gentile, sconosciuta media', () {
      expect(TonoLoki.predefinito('minore'), TonoLoki.scherzoso);
      expect(TonoLoki.predefinito(null), TonoLoki.deciso);
      expect(TonoLoki.predefinito('adulto'), TonoLoki.aggressivo);
    });

    test('Nyx ed Echo restano bloccati finché non si sbloccano', () {
      final p = const ProfiloCoach(partite: 3, risolti: 3, giorniDaUltima: 6);
      expect(coach(scelto: 'nyx').apertura(p)!.chi.id, isNot('nyx'));
    });

    test('niente di vero da dire e nessuno specialista: silenzio', () {
      expect(coach().apertura(const ProfiloCoach(partite: 10, risolti: 8, giorniDaUltima: 0, ora: 15)), isNull);
    });

    test('nessun momento ma tema di uno specialista: frase del suo campo', () {
      final f = coach().apertura(const ProfiloCoach(partite: 10, risolti: 8, giorniDaUltima: 0, ora: 15, tema: 'Sport', statTema: StatTema(2, 1, 2)), specialista: Personaggio.loki)!;
      expect(f.situazione, SituazioneCoach.campo);
    });

    test('serie interrotta nel Daily', () {
      final f = coach().apertura(const ProfiloCoach(partite: 30, risolti: 20, giorniDaUltima: 1, daily: true, statoSerie: 'interrotta', serie: 9))!;
      expect(f.situazione, SituazioneCoach.serieInterrotta);
      expect(f.frase, contains('9'));
    });

    test('le frasi non si ripetono prima di due settimane', () {
      final usate = <String, String>{};
      final p = const ProfiloCoach(partite: 20, risolti: 15, giorniDaUltima: 5);
      final a = coach(scelto: 'nova', usate: usate).apertura(p)!.frase;
      final b = coach(scelto: 'nova', usate: usate).apertura(p)!.frase;
      expect(a, isNot(b));
    });

    test('lingua del giocatore e correzione dal server', () {
      final p = const ProfiloCoach();
      expect(coach(lingua: 'de').apertura(p)!.frase, startsWith('Unser erstes Wort'));
      final c = Coach(catalogo: cat, lingua: 'en', correzione: (l, it) => it.startsWith('Prima parola') ? 'Fixed' : null);
      expect(c.apertura(p)!.frase, 'Fixed');
    });

    test('il server può sostituire una lista senza build', () {
      final c2 = CatalogoCoach.da(json, {
        'situazioni': {
          SituazioneCoach.primo: {
            'nova': [{'it': 'Ciao!', 'en': 'Hi!'}],
          },
        },
      });
      expect(Coach(catalogo: c2, lingua: 'en').apertura(const ProfiloCoach())!.frase, 'Hi!');
    });
  });

  group('fine partita', () {
    const p = ProfiloCoach(partite: 40, vittorie: 30, risolti: 30, mediaTentativi: 8, mediaIndizi: 1.5, daily: true, migliorDaily: 4);
    test('record Daily', () {
      final f = coach().finale(p, const EsitoCoach(risolta: true, tentativi: 3, indizi: 1, parola: 'mare'))!;
      expect(f.situazione, SituazioneCoach.recordDaily);
      expect(f.frase, contains('3'));
    });
    test('persa ma vicina: cita la parola migliore', () {
      final f = coach().finale(p, const EsitoCoach(risolta: false, tentativi: 10, indizi: 3, parola: 'mare', migliore: 'onda', migliorePct: 82))!;
      expect(f.situazione, SituazioneCoach.persaVicina);
      expect(f.frase, contains('onda'));
    });
    test('troppi indizi: consiglio e tasto Allenamento', () {
      final f = coach().finale(const ProfiloCoach(partite: 40, vittorie: 30, risolti: 30, mediaTentativi: 8, mediaIndizi: 1.2),
          const EsitoCoach(risolta: true, tentativi: 7, indizi: 4, parola: 'mare'))!;
      expect(f.situazione, SituazioneCoach.troppiIndizi);
      expect(f.passo, PassoCoach.allenamento);
    });
    test('prova di grado appena sbloccata: il tasto porta lì', () {
      final f = coach().finale(p, const EsitoCoach(risolta: true, tentativi: 3, indizi: 1, parola: 'mare', provaDisponibile: true))!;
      expect(f.passo, PassoCoach.prova);
    });
    test('partita normale nella media: nessun commento', () {
      expect(coach().finale(const ProfiloCoach(partite: 40, vittorie: 30, risolti: 30, mediaTentativi: 8, mediaIndizi: 1.5),
          const EsitoCoach(risolta: true, tentativi: 8, indizi: 2, parola: 'mare')), isNull);
    });
  });
}
