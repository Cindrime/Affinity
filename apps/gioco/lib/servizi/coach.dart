import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'aehtra_gioco.dart';
import 'aspetto_remoto.dart';
import 'dati.dart';
import 'lingua.dart';
import 'versione_catalogo.dart';

/// I personaggi come coach personali nel gioco (13/12/2026). Le regole sono nel motore (`Coach`),
/// le frasi in `assets/dati/coach_frasi.json` (6 lingue). Qui si collegano ai dati del giocatore.
///
/// Controlli dal pannello admin, senza build:
/// - interruttore `funzioni.personaggi_adattivi` (Impostazioni › Interruttori): spento = frasi di prima;
/// - regola `coach.frasi` (stessa forma del file): sostituisce o aggiunge le frasi di una situazione/coach;
/// - `testi` del manifesto (lingua|frase italiana): corregge una sola frase in una lingua;
/// - regole numeriche `personaggi.giorniRitorno` (3) e `personaggi.ripetizioneGiorni` (14).
///
/// Scelte del giocatore (sul telefono): il coach (Profilo › Personaggi, predefinito «automatico») e il tono
/// di Loki (Impostazioni). Il tono predefinito dipende dalla fascia d'età (PR età: chiave
/// `allusive-fascia-eta`): minorenni = scherzoso, non detta = deciso, adulti = aggressivo.
class CoachGioco {
  CoachGioco._();

  static const chiaveCoach = 'allusive-coach';
  static const chiaveTono = 'allusive-tono-loki';
  static const chiaveUsate = 'allusive-coach-usate';
  static const chiaveFascia = 'allusive-fascia-eta';

  static bool get attivo => AspettoRemoto.funzione('personaggi_adattivi');

  /// Fase successiva (frasi in diretta con un modello gratuito, vedi allusive-personaggi/api-live.md): se
  /// qualcuno collega qui un fornitore, il coach prova prima la frase in diretta e, se non arriva in tempo,
  /// è vuota o svela la parola, usa la frase pronta. Oggi è null: solo frasi pronte, nessuna chiamata.
  static Future<String?> Function(Map<String, Object?> contesto)? fraseLive;

  static Map<String, dynamic>? _json;

  /// Solo per le prove.
  static void perProve(Map<String, dynamic> catalogo) => _json = catalogo;

  /// Legge il file delle frasi (una volta sola).
  static Future<void> carica() async {
    if (_json != null) return;
    try {
      final dati = jsonDecode(await rootBundle.loadString('assets/dati/coach_frasi.json')) as Map<String, dynamic>;
      _json = testiCoach(dati);
    } catch (_) {
      _json = const {};
    }
  }

  static Future<CatalogoCoach> _catalogo() async {
    await carica();
    return CatalogoCoach.da(_json!, AspettoRemoto.regola<Map>('coach.frasi', const {}));
  }

  /// Le scritte del coach nei menu (sezione «interfaccia» del file, 6 lingue; il server le corregge con i `testi`).
  /// Prima che il file sia letto si vede [italiano].
  static String testo(String chiave, String italiano, [Map<String, Object?>? valori]) {
    final voce = (_json?['interfaccia'] as Map?)?[chiave];
    final it = voce is Map && voce['it'] is String ? voce['it'] as String : italiano;
    final l = Lingua.codice.value;
    final t = AspettoRemoto.testo(l, it) ?? (voce is Map && voce[l] is String ? voce[l] as String : it);
    return valori == null ? t : riempiSegnaposto(t, valori);
  }

  static String nomeTono(TonoLoki t) => switch (t) {
        TonoLoki.scherzoso => testo('loki.scherzoso', 'Scherzoso'),
        TonoLoki.deciso => testo('loki.deciso', 'Deciso'),
        TonoLoki.aggressivo => testo('loki.aggressivo', 'Aggressivo'),
      };

  /// Una frase di esempio di Loki per quel tono (dal suo campo), già nella lingua del giocatore.
  static String? esempioLoki(TonoLoki t) {
    if (_json == null) return null;
    final frasi = CatalogoCoach.da(_json!, AspettoRemoto.regola<Map>('coach.frasi', const {})).frasi(SituazioneCoach.campo, 'loki', t);
    if (frasi.isEmpty) return null;
    final f = frasi.last;
    return AspettoRemoto.testo(Lingua.codice.value, f['it']!) ?? f[Lingua.codice.value] ?? f['it'];
  }

  // ---------------------------------------------------------------- scelte del giocatore

  /// Il coach scelto (null = automatico: parla chi è scritto per quel momento).
  static String? scelto(SharedPreferences p) {
    final c = p.getString(chiaveCoach);
    return c == null || Coach.personaggio(c) == null ? null : c;
  }

  static Future<void> scegli(SharedPreferences p, String? id) async {
    if (id == null) {
      await p.remove(chiaveCoach);
    } else {
      await p.setString(chiaveCoach, id);
    }
  }

  /// 'minore', 'adulto' o null (non ha risposto o preferisce non dirlo).
  static String? fascia(SharedPreferences p) => switch (p.getString(chiaveFascia)) {
        'sotto14' || '14-17' || '<14' || 'minore' => 'minore',
        '18-24' || '25-34' || '35-44' || '45+' || '18+' || 'adulto' => 'adulto',
        _ => null,
      };

  static TonoLoki tonoPredefinito(SharedPreferences p) => TonoLoki.predefinito(fascia(p));

  /// Il tono di Loki: la scelta del giocatore, se c'è, altrimenti quello per la sua fascia d'età.
  static TonoLoki tono(SharedPreferences p) => TonoLoki.daNome(p.getString(chiaveTono)) ?? tonoPredefinito(p);

  /// Vero se il giocatore ha scelto il tono a mano.
  static bool tonoAMano(SharedPreferences p) => TonoLoki.daNome(p.getString(chiaveTono)) != null;

  static Future<void> scegliTono(SharedPreferences p, TonoLoki? t) async {
    if (t == null) {
      await p.remove(chiaveTono);
    } else {
      await p.setString(chiaveTono, t.name);
    }
  }

  // ---------------------------------------------------------------- dati del giocatore

  static String _oggi() => Progressi.giorno(DateTime.now());

  /// Quello che il coach sa del giocatore PRIMA della partita (va preso a inizio partita:
  /// a fine partita i progressi sono già aggiornati).
  static ProfiloCoach profilo(Gioco g, Enigma e, Modo modo, {DateTime? adesso}) {
    final pr = g.progressi, ora = adesso ?? DateTime.now();
    final oggi = Progressi.giorno(ora), ieri = Progressi.giorno(ora.subtract(const Duration(days: 1)));
    DateTime? giornoDi(Map x) => DateTime.tryParse('${x['q'] ?? ''}'.split('T').first);
    int? giorniDaUltima;
    if (pr.storico.isNotEmpty) {
      final d = giornoDi(pr.storico.first);
      if (d != null) giorniDaUltima = DateTime.parse(oggi).difference(d).inDays;
    }
    final daily = modo == Modo.daily;
    final stato = pr.statoSerie(oggi);
    final tema = g.temaDi(e);
    final x = tema == null ? null : pr.perTema[tema];
    ({String parola, bool risolta, int tentativi})? diIeri;
    int? migliorDaily;
    for (final s in pr.storico) {
      if (s['m'] != Modo.daily.name) continue;
      if (diIeri == null && '${s['q'] ?? ''}'.startsWith(ieri) && s['p'] is String) {
        diIeri = (parola: s['p'] as String, risolta: s['r'] == true, tentativi: (s['t'] as num?)?.toInt() ?? 0);
      }
      if (s['r'] == true && s['t'] is num) {
        final t = (s['t'] as num).toInt();
        if (migliorDaily == null || t < migliorDaily) migliorDaily = t;
      }
    }
    String? ultimaTrovata;
    for (final s in pr.storico) {
      if (s['r'] == true && s['p'] is String) {
        ultimaTrovata = s['p'] as String;
        break;
      }
    }
    return ProfiloCoach(
      partite: pr.partite, vittorie: pr.vittorie, risolti: pr.risolti.length,
      giorniDaUltima: giorniDaUltima, ultimaTrovata: ultimaTrovata, daily: daily,
      statoSerie: stato.tipo.name, serie: stato.serie, recordSerie: pr.recordSerie,
      tema: tema, temaDebole: tema != null && tema == g.temaDebole,
      statTema: x == null || x.isEmpty || x[0] == 0 ? null : StatTema(x[0], x.length > 1 ? x[1] : 0, x.length > 2 ? x[2] / x[0] : 0),
      ieri: daily ? diIeri : null, ora: ora.hour,
      mediaTentativi: pr.mediaTentativi, mediaIndizi: pr.vittorie == 0 ? 0 : pr.indiziTotali / pr.vittorie,
      daRipassare: pr.ripasso.any((r) => r['id'] == e.id), migliorDaily: migliorDaily,
    );
  }

  static Future<Coach> _coach(SharedPreferences p) async {
    final usate = <String, String>{};
    try {
      final m = jsonDecode(p.getString(chiaveUsate) ?? '{}') as Map;
      final limite = Progressi.giorno(DateTime.now().subtract(const Duration(days: 60)));
      for (final e in m.entries) {
        // si tengono solo gli ultimi due mesi
        if ('${e.value}'.compareTo(limite) >= 0) usate['${e.key}'] = '${e.value}';
      }
    } catch (_) {}
    return Coach(
      catalogo: await _catalogo(), lingua: Lingua.codice.value, scelto: scelto(p), tono: tono(p),
      correzione: AspettoRemoto.testo, usate: usate, oggi: _oggi(),
      ripetizioneGiorni: AspettoRemoto.regola<int>('personaggi.ripetizioneGiorni', 14),
      giorniRitorno: AspettoRemoto.regola<int>('personaggi.giorniRitorno', 3),
      nomeTema: (t) => tr(t),
    );
  }

  static Future<void> _ricorda(SharedPreferences p, Coach c) async {
    try {
      await p.setString(chiaveUsate, jsonEncode(c.usate));
    } catch (_) {}
  }

  static FraseCoach _rifinisci(FraseCoach f, String testo) =>
      FraseCoach(f.chi, Lingua.singolari(testo, Lingua.codice.value), situazione: f.situazione, impronta: f.impronta, passo: f.passo);

  /// Frase in diretta (fase successiva) con ripiego sulla frase pronta.
  static Future<FraseCoach> _conLive(FraseCoach f, Enigma e, Map<String, Object?> contesto) async {
    final live = fraseLive;
    if (live == null) return _rifinisci(f, f.frase);
    try {
      final t = await live({...contesto, 'coach': f.chi.id, 'situazione': f.situazione, 'lingua': Lingua.codice.value, 'pronta': f.frase})
          .timeout(const Duration(seconds: 2));
      if (t != null && t.trim().isNotEmpty && AehtraGioco.nonSvela(t, e.parola, e.forme)) return _rifinisci(f, t.trim());
    } catch (_) {}
    return _rifinisci(f, f.frase);
  }

  /// La frase d'apertura per il momento del giocatore, o null (silenzio).
  static Future<FraseCoach?> apertura(Gioco g, Enigma e, ProfiloCoach profilo, {Personaggio? specialista}) async {
    final c = await _coach(g.prefs);
    final f = c.apertura(profilo, specialista: specialista);
    if (f == null || !AehtraGioco.nonSvela(f.frase, e.parola, e.forme)) return null;
    await _ricorda(g.prefs, c);
    return _conLive(f, e, {'momento': 'apertura'});
  }

  static final _finali = Expando<FraseCoach>('coach-finale');

  /// Calcola il commento finale e lo lega alla partita: la fine partita lo prende con [finaleDi].
  static Future<void> preparaFinale(Gioco g, Partita p, ProfiloCoach prima, Ricompensa r, {Personaggio? specialista}) async {
    final f = await finale(g, p, prima, r, specialista: specialista);
    if (f != null) _finali[p] = f;
  }

  /// Il commento del coach per questa partita (null = nessuno: resta quello di prima).
  static FraseCoach? finaleDi(Partita p) => _finali[p];

  /// Il commento di fine partita (uno solo), o null se non c'è niente di vero da dire.
  static Future<FraseCoach?> finale(Gioco g, Partita p, ProfiloCoach prima, Ricompensa r, {Personaggio? specialista}) async {
    final c = await _coach(g.prefs);
    final esito = EsitoCoach(
      risolta: p.risolta, tentativi: p.tentativi.length, indizi: p.indiziUsati, parola: p.enigma.parola,
      migliore: p.classifica.where((t) => t.parola != p.enigma.parola).firstOrNull?.parola,
      migliorePct: p.tentativi.isEmpty ? 0 : p.tentativi.map((t) => t.percentuale).reduce((a, b) => a > b ? a : b).round(),
      serieDopo: prima.daily ? g.progressi.serieDaily : 0,
      provaDisponibile: r.provaSbloccata,
    );
    final f = c.finale(prima, esito, specialista: specialista);
    if (f == null) return null;
    await _ricorda(g.prefs, c);
    return _conLive(f, p.enigma, {'momento': 'finale', 'risolta': p.risolta, 'tentativi': p.tentativi.length});
  }
}
