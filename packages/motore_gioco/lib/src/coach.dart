import 'commenti.dart';
import 'testo.dart';

/// I personaggi come coach personali (13/12/2026, proposta approvata da Andrei).
///
/// Il coach non commenta a caso: guarda il «momento» del giocatore (primo giorno, ritorno dopo una pausa,
/// serie interrotta o da record, tema debole o forte, com'è andata ieri, ora insolita) e a fine partita
/// sceglie UN solo commento vero (record, ripresa di una parola persa, consiglio su indizi o tentativi…).
/// Se non c'è niente di vero da dire, tace.
///
/// Le frasi non stanno nel codice: sono in un catalogo (`assets/dati/coach_frasi.json` dell'app), con le
/// 6 lingue una accanto all'altra, che il server può correggere o allargare senza build. Questo file contiene
/// solo le regole (niente Flutter), così si provano con `dart test`.

/// Quanto può provocare Loki. Si sceglie in Impostazioni; il predefinito dipende dalla fascia d'età.
enum TonoLoki {
  scherzoso,
  deciso,
  aggressivo;

  static TonoLoki? daNome(String? n) {
    for (final t in values) {
      if (t.name == n) return t;
    }
    return null;
  }

  /// Andrei (13/12): Loki può essere aggressivo, ma per i minorenni il predefinito è più basso.
  /// [categoria] = 'minore', 'adulto' o null (non ha risposto / preferisce non dirlo): sconosciuta = livello medio.
  static TonoLoki predefinito(String? categoria) => switch (categoria) {
        'minore' => TonoLoki.scherzoso,
        'adulto' => TonoLoki.aggressivo,
        _ => TonoLoki.deciso,
      };
}

/// Le situazioni che il coach riconosce. L'ordine delle liste è la priorità: vince la prima vera.
class SituazioneCoach {
  SituazioneCoach._();
  // apertura della partita
  static const primo = 'apertura.primo';
  static const ritorno = 'apertura.ritorno';
  static const serieInterrotta = 'apertura.serie_interrotta';
  static const serieRecord = 'apertura.serie_record';
  static const serieTraguardo = 'apertura.serie_traguardo';
  static const temaDebole = 'apertura.tema_debole';
  static const temaForte = 'apertura.tema_forte';
  static const temaNuovo = 'apertura.tema_nuovo';
  static const ieriPersa = 'apertura.ieri_persa';
  static const ieriVeloce = 'apertura.ieri_veloce';
  static const notte = 'apertura.notte';
  static const mattina = 'apertura.mattina';
  /// Nessun momento particolare: parla solo lo specialista del tema, con una frase del suo campo.
  static const campo = 'apertura.campo';

  // fine partita
  static const ripresa = 'finale.ripresa';
  static const recordDaily = 'finale.record_daily';
  static const debolevinto = 'finale.tema_debole_vinto';
  static const serieAllungata = 'finale.serie_allungata';
  static const meglioMedia = 'finale.meglio_media';
  static const troppiIndizi = 'finale.consiglio_indizi';
  static const troppiTentativi = 'finale.consiglio_tentativi';
  static const persaVicina = 'finale.persa_vicina';
  static const persaLontana = 'finale.persa_lontana';

  static const apertura = [
    primo, ritorno, serieInterrotta, serieRecord, serieTraguardo, temaDebole, temaForte, temaNuovo,
    ieriPersa, ieriVeloce, notte, mattina,
  ];
  static const finale = [
    ripresa, recordDaily, debolevinto, serieAllungata, meglioMedia, troppiIndizi, troppiTentativi, persaVicina, persaLontana,
  ];
}

/// Statistiche del giocatore su un tema.
class StatTema {
  final int partite, vittorie;
  final double indiziMedi;
  const StatTema(this.partite, this.vittorie, this.indiziMedi);
}

/// Tutto quello che il coach sa del giocatore PRIMA della partita (calcolato dall'app dai progressi).
class ProfiloCoach {
  final int partite, vittorie, risolti;
  /// Giorni dall'ultima partita (null = mai giocato).
  final int? giorniDaUltima;
  /// L'ultima parola trovata (per «l'ultima parola che hai trovato era…»).
  final String? ultimaTrovata;
  final bool daily;
  /// Stato della serie Daily oggi: 'interrotta', 'accesa', 'coperta', 'fatta', 'nessuna'.
  final String statoSerie;
  final int serie, recordSerie;
  final String? tema;
  final bool temaDebole;
  final StatTema? statTema;
  /// Il Daily di ieri: parola, trovata o no, tentativi.
  final ({String parola, bool risolta, int tentativi})? ieri;
  final int ora;
  final double mediaTentativi, mediaIndizi;
  /// La parola di questa partita era tra quelle da ripassare (persa qualche giorno fa).
  final bool daRipassare;
  /// Il miglior Daily vinto finora (meno tentativi), null se mai vinto.
  final int? migliorDaily;

  const ProfiloCoach({
    this.partite = 0, this.vittorie = 0, this.risolti = 0, this.giorniDaUltima, this.ultimaTrovata, this.daily = false,
    this.statoSerie = 'nessuna', this.serie = 0, this.recordSerie = 0, this.tema, this.temaDebole = false, this.statTema,
    this.ieri, this.ora = 12, this.mediaTentativi = 0, this.mediaIndizi = 0, this.daRipassare = false, this.migliorDaily,
  });
}

/// Come è finita la partita (per il commento finale).
class EsitoCoach {
  final bool risolta;
  final int tentativi, indizi;
  final String parola;
  final String? migliore;
  /// Percentuale migliore raggiunta (0-100).
  final int migliorePct;
  /// Serie Daily dopo questa partita (0 se non era un Daily).
  final int serieDopo;
  /// Dopo la partita la prova di grado è disponibile.
  final bool provaDisponibile;
  const EsitoCoach({
    required this.risolta, required this.tentativi, required this.indizi, required this.parola, this.migliore,
    this.migliorePct = 0, this.serieDopo = 0, this.provaDisponibile = false,
  });
}

/// Il «prossimo passo» proposto sotto la frase finale: porta a una modalità che esiste già.
enum PassoCoach { allenamento, prova }

/// Una frase scelta: chi parla, la situazione, il testo già nella lingua del giocatore.
class FraseCoach extends Commento {
  final String situazione;
  /// Impronta della frase (per non ripeterla troppo presto).
  final String impronta;
  final PassoCoach? passo;
  const FraseCoach(super.chi, super.frase, {required this.situazione, required this.impronta, this.passo});
}

/// Il catalogo delle frasi: situazione → coach → lista di frasi (Loki: tono → lista).
/// Ogni frase è una mappa lingua → testo (`it` obbligatorio), con segnaposto `{x}`.
class CatalogoCoach {
  final Map<String, Map<String, Object>> _s;
  CatalogoCoach._(this._s);

  factory CatalogoCoach.vuoto() => CatalogoCoach._({});

  /// Legge il catalogo (JSON già decodificato). [correzioni] (dal server, stessa forma) sostituisce,
  /// per ogni situazione e coach, la lista intera: così si correggono o si aggiungono frasi senza build.
  factory CatalogoCoach.da(Map<String, dynamic> base, [Object? correzioni]) {
    final out = <String, Map<String, Object>>{};
    void unisci(Object? sorgente) {
      if (sorgente is! Map) return;
      // Le correzioni storiche possono essere una mappa di situazioni senza intestazione.
      for (final campo in ['version', 'versione']) {
        final v = sorgente[campo];
        if (sorgente.containsKey(campo) && (v is! int || v != 1)) return;
      }
      final sit = sorgente.containsKey('situazioni') ? sorgente['situazioni'] : sorgente;
      if (sit is! Map) return;
      for (final e in sit.entries) {
        if (e.value is! Map || '${e.key}'.startsWith('@')) continue;
        for (final c in (e.value as Map).entries) {
          final v = _leggiVoce(c.value);
          if (v != null) {
            final m = out.putIfAbsent('${e.key}', () => {});
            m['${c.key}'] = v;
          }
        }
      }
    }
    unisci(base);
    unisci(correzioni);
    return CatalogoCoach._(out);
  }

  static Object? _leggiVoce(Object? v) {
    if (v is List) {
      final l = _frasi(v);
      return l.isEmpty ? null : l;
    }
    if (v is Map) {
      final toni = <String, List<Map<String, String>>>{};
      for (final t in v.entries) {
        if (t.value is List) {
          final l = _frasi(t.value as List);
          if (l.isNotEmpty) toni['${t.key}'] = l;
        }
      }
      return toni.isEmpty ? null : toni;
    }
    return null;
  }

  static List<Map<String, String>> _frasi(List l) => [
        for (final f in l)
          if (f is Map && f['it'] is String && (f['it'] as String).trim().isNotEmpty)
            {for (final e in f.entries) if (e.value is String && (e.value as String).trim().isNotEmpty) '${e.key}': e.value as String}
          else if (f is String && f.trim().isNotEmpty)
            {'it': f},
      ];

  Iterable<String> get situazioni => _s.keys;

  /// I coach che hanno frasi per quella situazione, nell'ordine del catalogo (= preferenza automatica).
  List<String> coach(String situazione) => [...?_s[situazione]?.keys];

  /// Le frasi di [coach] in quella situazione (per Loki quelle del [tono], con ripiego su «deciso»).
  List<Map<String, String>> frasi(String situazione, String coach, [TonoLoki tono = TonoLoki.deciso]) {
    final v = _s[situazione]?[coach];
    if (v is List<Map<String, String>>) return v;
    if (v is Map<String, List<Map<String, String>>>) {
      return v[tono.name] ?? v[TonoLoki.deciso.name] ?? v.values.first;
    }
    return const [];
  }

  /// Tutte le frasi (per i controlli: lingue, segnaposto, genere).
  Iterable<({String situazione, String coach, String? tono, Map<String, String> frase})> get tutte sync* {
    for (final s in _s.entries) {
      for (final c in s.value.entries) {
        final v = c.value;
        if (v is List<Map<String, String>>) {
          for (final f in v) {
            yield (situazione: s.key, coach: c.key, tono: null, frase: f);
          }
        } else if (v is Map<String, List<Map<String, String>>>) {
          for (final t in v.entries) {
            for (final f in t.value) {
              yield (situazione: s.key, coach: c.key, tono: t.key, frase: f);
            }
          }
        }
      }
    }
  }
}

/// Le regole del coach. Non tiene stato: le frasi già usate le passa l'app (salvate sul telefono).
class Coach {
  final CatalogoCoach catalogo;
  /// Lingua del giocatore ('it', 'en', …).
  final String lingua;
  /// Coach scelto dal giocatore nel Profilo (null = automatico, secondo il momento).
  final String? scelto;
  final TonoLoki tono;
  /// Correzione del server per una frase già tradotta (`testi` del manifesto): lingua, frase italiana → testo.
  final String? Function(String lingua, String italiano)? correzione;
  /// Impronta della frase → giorno (aaaa-mm-gg) in cui è stata detta.
  final Map<String, String> usate;
  final String oggi;
  /// Una frase non torna prima di questi giorni (se ce ne sono altre libere).
  final int ripetizioneGiorni;
  /// Da quanti giorni senza giocare si parla di «ritorno».
  final int giorniRitorno;
  /// Nome del tema nella lingua del giocatore.
  final String Function(String tema) nomeTema;

  Coach({
    required this.catalogo, this.lingua = 'it', this.scelto, this.tono = TonoLoki.deciso, this.correzione,
    Map<String, String>? usate, this.oggi = '', this.ripetizioneGiorni = 14, this.giorniRitorno = 3, String Function(String)? nomeTema,
  })  : usate = usate ?? {},
        nomeTema = nomeTema ?? ((t) => t);

  static Personaggio? personaggio(String id) {
    for (final p in Personaggio.tutti) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Le situazioni vere per l'apertura, in ordine di priorità.
  List<String> situazioniApertura(ProfiloCoach p) {
    final st = p.statTema;
    return [
      if (p.partite == 0) SituazioneCoach.primo,
      if (p.giorniDaUltima != null && p.giorniDaUltima! >= giorniRitorno) SituazioneCoach.ritorno,
      if (p.daily && p.statoSerie == 'interrotta' && p.serie >= 2) SituazioneCoach.serieInterrotta,
      if (p.daily && _serieViva(p) && p.serie + 1 > p.recordSerie && p.recordSerie >= 3) SituazioneCoach.serieRecord,
      if (p.daily && _serieViva(p) && const {7, 14, 30, 50, 100, 365}.contains(p.serie + 1)) SituazioneCoach.serieTraguardo,
      if (p.tema != null && p.temaDebole && st != null) SituazioneCoach.temaDebole,
      if (p.tema != null && st != null && st.partite >= 4 && st.vittorie / st.partite >= .75) SituazioneCoach.temaForte,
      if (p.tema != null && st == null && p.partite >= 5) SituazioneCoach.temaNuovo,
      if (p.daily && p.ieri != null && !p.ieri!.risolta) SituazioneCoach.ieriPersa,
      if (p.daily && p.ieri != null && p.ieri!.risolta && p.ieri!.tentativi <= 3) SituazioneCoach.ieriVeloce,
      if (p.partite > 0 && p.ora < 5) SituazioneCoach.notte,
      if (p.partite > 0 && p.ora >= 5 && p.ora < 7) SituazioneCoach.mattina,
    ];
  }

  static bool _serieViva(ProfiloCoach p) => p.statoSerie == 'accesa' || p.statoSerie == 'coperta';

  /// La frase di apertura, o null se non c'è niente di vero da dire (e il tema non ha uno specialista).
  /// [specialista] = il personaggio del campo della parola (se sbloccato): ha la precedenza nel suo campo.
  FraseCoach? apertura(ProfiloCoach p, {Personaggio? specialista}) {
    final st = p.statTema;
    final valori = <String, Object?>{
      'giorni': p.giorniDaUltima, 'w': p.ultimaTrovata ?? '', 'serie': p.serie, 'dopo': p.serie + 1, 'record': p.recordSerie,
      'tema': p.tema == null ? '' : nomeTema(p.tema!), 'n': st?.partite, 'v': st?.vittorie,
      'indizi': st == null ? '' : _decimale(st.indiziMedi), 'ora': '${p.ora}:00',
      if (p.ieri != null) ...{'w': p.ieri!.parola, 't': p.ieri!.tentativi},
    };
    for (final s in situazioniApertura(p)) {
      // «l'ultima parola che hai trovato» serve solo al ritorno: senza, la frase con {w} non si usa
      final f = _scegli(s, p.risolti, valori, specialista: specialista, richiede: s == SituazioneCoach.ritorno && p.ultimaTrovata == null ? const {'w'} : const {});
      if (f != null) return f;
    }
    if (specialista != null) return _scegli(SituazioneCoach.campo, p.risolti, valori, specialista: specialista, soloSpecialista: true);
    return null;
  }

  /// Le situazioni vere a fine partita, in ordine di priorità.
  List<String> situazioniFinale(ProfiloCoach p, EsitoCoach e) {
    final esperto = p.vittorie >= 5;
    return [
      if (e.risolta && p.daRipassare) SituazioneCoach.ripresa,
      if (e.risolta && p.daily && p.migliorDaily != null && e.tentativi < p.migliorDaily!) SituazioneCoach.recordDaily,
      if (e.risolta && p.temaDebole) SituazioneCoach.debolevinto,
      if (e.risolta && p.daily && e.serieDopo >= 3) SituazioneCoach.serieAllungata,
      if (e.risolta && esperto && e.tentativi <= p.mediaTentativi - 2) SituazioneCoach.meglioMedia,
      if (e.risolta && esperto && e.indizi >= 3 && e.indizi >= p.mediaIndizi + 1.5) SituazioneCoach.troppiIndizi,
      if (e.risolta && e.tentativi >= 12 && (p.mediaTentativi == 0 || e.tentativi >= p.mediaTentativi * 1.8)) SituazioneCoach.troppiTentativi,
      if (!e.risolta && e.migliorePct >= 70 && e.migliore != null) SituazioneCoach.persaVicina,
      if (!e.risolta && e.migliorePct < 30 && e.tentativi >= 3) SituazioneCoach.persaLontana,
    ];
  }

  /// Il commento di fine partita (uno solo), con il prossimo passo se ce n'è uno utile.
  FraseCoach? finale(ProfiloCoach p, EsitoCoach e, {Personaggio? specialista}) {
    final valori = <String, Object?>{
      'w': e.parola, 't': e.tentativi, 'media': _decimale(p.mediaTentativi), 'indizi': e.indizi,
      'mediaIndizi': _decimale(p.mediaIndizi), 'b': e.migliorePct, 'migliore': e.migliore ?? '', 'serie': e.serieDopo,
      'tema': p.tema == null ? '' : nomeTema(p.tema!), 'record': p.migliorDaily,
    };
    for (final s in situazioniFinale(p, e)) {
      final f = _scegli(s, p.risolti, valori, specialista: specialista);
      if (f == null) continue;
      final passo = e.provaDisponibile
          ? PassoCoach.prova
          : (p.temaDebole && (s == SituazioneCoach.debolevinto || !e.risolta)) || s == SituazioneCoach.troppiIndizi
              ? PassoCoach.allenamento
              : null;
      return FraseCoach(f.chi, f.frase, situazione: s, impronta: f.impronta, passo: passo);
    }
    return null;
  }

  FraseCoach? _scegli(String situazione, int risolti, Map<String, Object?> valori,
      {Personaggio? specialista, bool soloSpecialista = false, Set<String> richiede = const {}}) {
    final candidati = [
      for (final id in catalogo.coach(situazione))
        if (personaggio(id) case final p? when risolti >= p.sblocco) p,
    ];
    if (candidati.isEmpty) return null;
    Personaggio? chi;
    if (specialista != null && candidati.any((c) => c.id == specialista.id)) {
      chi = specialista;
    } else if (soloSpecialista) {
      return null;
    } else if (scelto != null && candidati.any((c) => c.id == scelto)) {
      chi = candidati.firstWhere((c) => c.id == scelto);
    } else {
      chi = candidati.first;
    }
    var frasi = catalogo.frasi(situazione, chi.id, tono);
    if (richiede.isNotEmpty) frasi = frasi.where((f) => !richiede.any((k) => f['it']!.contains('{$k}'))).toList();
    // una frase con un segnaposto senza valore non si dice
    frasi = frasi.where((f) => !RegExp(r'\{(\w+)\}').allMatches(f['it']!).any((m) => valori[m.group(1)] == null || valori[m.group(1)] == '')).toList();
    if (frasi.isEmpty) return null;
    final f = _menoRecente(frasi);
    final impronta = improntaDi(f['it']!);
    usate[impronta] = oggi;
    final testo = correzione?.call(lingua, f['it']!) ?? f[lingua] ?? f['it']!;
    return FraseCoach(chi, riempiSegnaposto(testo, valori), situazione: situazione, impronta: impronta);
  }

  /// La prima frase mai usata o usata più di [ripetizioneGiorni] fa; se non c'è, la meno recente.
  Map<String, String> _menoRecente(List<Map<String, String>> frasi) {
    Map<String, String>? migliore;
    String? quando;
    for (final f in frasi) {
      final u = usate[improntaDi(f['it']!)];
      if (u == null || (oggi.isNotEmpty && _giorni(u, oggi) >= ripetizioneGiorni)) return f;
      if (quando == null || u.compareTo(quando) < 0) {
        quando = u;
        migliore = f;
      }
    }
    return migliore ?? frasi.first;
  }

  static int _giorni(String da, String a) {
    final x = DateTime.tryParse(da), y = DateTime.tryParse(a);
    if (x == null || y == null) return 0;
    return y.difference(x).inDays;
  }

  String _decimale(double v) => v == v.roundToDouble() ? '${v.round()}' : decimaleMotore(v, 1);

  /// Impronta corta e stabile della frase italiana (FNV-1a a 32 bit).
  static String improntaDi(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(36);
  }
}
