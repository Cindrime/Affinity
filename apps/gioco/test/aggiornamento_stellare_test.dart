import 'dart:convert';
import 'dart:io';
import 'package:aehtra_core/aehtra_core.dart';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/acquisti_plus.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/dati_account.dart';
import 'package:affinity/servizi/effetti.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/modi.dart';
import 'package:affinity/servizi/pubblicita.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/condividi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const lingue = {
    'it': ['risolto', 'non risolto', '1 tentativo · 1 indizio'],
    'en': ['solved', 'not solved', '1 guess · 1 hint'],
    'es': ['resuelto', 'sin resolver', '1 intento · 1 pista'],
    'de': ['gelöst', 'nicht gelöst', '1 Versuch · 1 Hinweis'],
    'pt': ['resolvido', 'não resolvido', '1 tentativa · 1 dica'],
    'fr': ['résolu', 'non résolu', '1 essai · 1 indice'],
  };
  for (final entry in lingue.entries) {
    final lingua = entry.key;
    test('Invito, cartolina e percorso Daily · $lingua', () {
      Lingua.perProve(
          lingua,
          lingua == 'it'
              ? {}
              : Map<String, String>.from((jsonDecode(
                  File('assets/lingue/$lingua.json').readAsStringSync()) as Map)
                ..remove('@meta')));
      final link = linkSchedaDaily(
          attiva: true, lingua: lingua, id: 'p002', risolta: true, indizi: 1)!;
      final testo =
          percorsoDaily(risolta: true, valori: [100], indizi: 1, link: link);
      expect(testo,
          'Allusive · Daily ${entry.value.first}\n${entry.value.last}\n✦\n$link');
      expect(
          percorsoDaily(
              risolta: false,
              valori: List.filled(9, 65),
              indizi: 2,
              link: link),
          allOf(startsWith('Allusive · Daily ${entry.value[1]}\n'),
              endsWith('◇─◇─◇─◇─◇─◇─◇─◇\n◇\n$link')));
      final invito = tr(
          'Ti sfido su Allusive! Trova la parola nascosta di questo enigma{testo}: {e}',
          {
            'testo': tr(" (io ce l'ho fatta con {indiziUsati} indizi)",
                {'indiziUsati': 1}),
            'e': link
          });
      expect(invito, endsWith(link));
      expect(invito, isNot(contains('{')));
      expect(
          tr('{valori} tentativi  ·  {indizi} indizi',
              {'valori': 1, 'indizi': 1}).replaceAll('  ', ' '),
          entry.value.last);
      if (lingua != 'it') {
        expect(invito, isNot(contains('indizi')));
        expect(tr('Parola trovata'), isNot('Parola trovata'));
        expect(tr('Percorso esplorato'), isNot('Percorso esplorato'));
      }
    });
  }
  test('Il racconto nasconde forme brevi, apostrofi e segni speciali', () {
    expect(oscuraSoluzione("un tè e tè, attesa, tè verde", ['tè', 'tè verde']),
        'un ✦✦✦ e ✦✦✦, attesa, ✦✦✦');
    expect(
        oscuraSoluzione('L’ACQUA • C++ • re • resto', ["l'acqua", 'C++', 're']),
        '✦✦✦ • ✦✦✦ • ✦✦✦ • resto');
  });
  // Snapshot del formato v1, antecedente alle chiavi voce e bonus.
  for (final account in [false, true]) {
    test('Aggiornamento v1 e due riavvii · account $account', () async {
      final id = account ? 'AFF-28' : '';
      final vecchie = <String, Object>{
        'affinity-progressi-v1': jsonEncode({
          'nome': 'Elio',
          'risolti': ['p002', 'p003'],
          'partite': 44,
          'vittorie': 36,
          'punti': 7490,
          'monete': 1574,
          'gettoni': 11,
          'scudi': 3,
          'serie': 8,
          'record': 13,
          'ultimaDaily': '2026-12-27',
          'ritratto': 'ritratto_nova',
          'cornice': 'corona',
          'posseduti': ['corona', 'ritratto_nova', 'aurora'],
          'avventura': {'p002': 3},
          'recordMini': {'ponte': 7},
          'modi': {
            'classica': {'serie': 4, 'record': 9}
          },
        }),
        if (account)
          'affinity-account-v1':
              jsonEncode({'token': 'locale', 'codice': id, 'nick': 'elio'}),
        'affinity-musica': false,
        'affinity-suoni': false,
        'affinity-vibrazioni': false,
        'affinity-qualita-vfx': 'ultra',
        'allusive-lingua': 'fr',
        'pub-senza': true,
        'detective_casi_conclusi': <String>['corvo_ep1'],
        'affinity-regali-ritirati': <String>['prova-1'],
      };
      SharedPreferences.setMockInitialValues(vecchie);
      final backend = MockClient((r) async {
        expect(r.headers['authorization'], 'Bearer locale');
        if (r.url.path.endsWith('/aethra-stato'))
          return http.Response('{"inclusoInPlus":true}', 200);
        if (r.url.path.endsWith('/pubblicita-stato'))
          return http.Response('{"senzaPubblicita":true}', 200);
        fail('Richiesta inattesa ${r.url.path}');
      });
      for (var i = 0; i < 3; i++) {
        final p = await SharedPreferences.getInstance();
        final progressi = Progressi(p);
        final utente = Account(p,
            Server(base: 'https://test.invalid', client: backend), progressi);
        await DatiAccount.allinea(p, utente.codice);
        expect(DatiAccount.proprietario(p), id);
        expect(utente.registrato, account);
        if (account) expect(utente.nick, 'elio');
        final pubblicita = Pubblicita(p);
        expect(pubblicita.senzaPubblicita.value, isTrue);
        final acquisti = AcquistiPlus(utente)..pubblicita = pubblicita;
        await acquisti.carica();
        expect(acquisti.attivo, account);
        acquisti.dispose();
        Effetti.carica(p);
        GraficaVfx.carica(p);
        await Lingua.carica(p);
        expect(GraficaVfx.scelta.value, QualitaVfx.ultra);
        expect(Lingua.codice.value, 'fr');
        expect([
          Effetti.musica,
          Effetti.suoni,
          Effetti.vibrazioni,
          Effetti.voceMira
        ], [
          false,
          false,
          false,
          i > 0
        ]);
        expect([
          progressi.punti,
          progressi.monete,
          progressi.gettoni,
          progressi.scudi,
          progressi.serieDaily,
          progressi.recordSerie
        ], [
          7490,
          1574,
          11,
          3,
          8,
          13
        ]);
        expect(progressi.risolti, containsAll(['p002', 'p003']));
        expect(progressi.posseduti,
            containsAll(['corona', 'ritratto_nova', 'aurora']));
        expect(progressi.ritratto, 'ritratto_nova');
        expect(progressi.cornice, 'corona');
        expect(progressi.avventura['p002'], 3);
        expect(progressi.recordMini['ponte'], 7);
        expect(Modi(progressi).recordClassica, 9);
        expect(Modi(progressi).serieClassica, 4);
        expect(p.getStringList('detective_casi_conclusi'), ['corvo_ep1']);
        expect(p.getStringList('affinity-regali-ritirati'), ['prova-1']);
        if (i == 0) await Effetti.imposta(voceMira: true);
        progressi.dopoSalvataggio = null;
        await progressi.salva(verificaScrittura: true);
        SharedPreferences.setMockInitialValues(
            {for (final k in p.getKeys()) k: p.get(k)!});
      }
      backend.close();
    });
  }
}
