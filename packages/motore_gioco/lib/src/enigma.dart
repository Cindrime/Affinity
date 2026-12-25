import 'testo.dart';

/// Un enigma: la parola da indovinare e 5 indizi, dal più vago alla definizione.
class Enigma {
  final String id;
  final String parola;
  final String difficolta;
  final List<String> indizi;
  final List<String> forme;
  final bool daily;
  final String? spiegazione;
  final String autore;
  final String? tema;

  /// Una riga per indizio che spiega perché porta alla parola («la corona era per...»).
  /// Si mostra a fine partita; vuota per gli enigmi che non l'hanno ancora.
  final List<String> spiegazioni;

  /// 'internazionale', oppure il codice della sola lingua in cui vale ('it', 'en', 'es', 'pt', 'fr', 'de').
  /// «Internazionale» vuol dire «in tutte le lingue che ha»: possono essere anche solo due o tre (vedi [disponibileIn]).
  /// Null = non ancora etichettato: vale come internazionale.
  final String? portata;

  /// Il motivo dell'etichetta in una riga (per esempio «in inglese non c'è una parola comune»).
  final String? motivoPortata;

  /// Categoria e sottocategoria scelte da Surrexi (per il catalogo stanno in categorie.json).
  final String? categoria, sottocategoria;

  /// La parola italiana del concetto, per gli enigmi che in italiano non ci sono (serve a statistiche e difficoltà).
  final String? parolaIt;

  /// Le versioni nelle 6 lingue (dicembre 2026): per ogni codice ('en', 'de'...) risposte accettate,
  /// 5 indizi e spiegazioni. Stessa parola per tutti: cambia solo la lingua in cui si gioca.
  final Map<String, Map<String, dynamic>> lingue;

  /// La lingua in cui sono scritti parola, indizi e forme di questo oggetto.
  final String lingua;

  const Enigma({
    required this.id,
    required this.parola,
    required this.indizi,
    this.difficolta = 'normal',
    this.forme = const [],
    this.daily = false,
    this.autore = 'catalogo',
    this.spiegazione,
    this.tema,
    this.spiegazioni = const [],
    this.portata,
    this.motivoPortata,
    this.categoria,
    this.sottocategoria,
    this.parolaIt,
    this.lingue = const {},
    this.lingua = 'it',
  });

  /// Ha risposte e indizi in quella lingua?
  bool haLingua(String l) {
    if (l == lingua) return true;
    final x = lingue[l];
    return x != null && (x['accettate'] as List?)?.isNotEmpty == true && ((x['indizi'] as List?)?.length ?? 0) >= 3;
  }

  /// La parola in italiano (chiave comune per mappa, statistiche e server), in qualunque lingua si giochi.
  String get parolaItaliana {
    if (lingua == 'it') return parola;
    final acc = lingue['it']?['accettate'];
    return acc is List && acc.isNotEmpty ? acc.first.toString().trim().toLowerCase() : parolaIt ?? parola;
  }

  /// Le 6 lingue del gioco.
  static const lingueGioco = ['it', 'en', 'es', 'pt', 'fr', 'de'];

  /// Si può giocare davvero in [l]: l'etichetta lo permette E c'è la versione in quella lingua.
  /// Un enigma senza traduzione non esce mai nelle altre lingue (prima restava in italiano).
  bool disponibileIn(String l) => giocabileIn(l) && haLingua(l);

  /// Ha la versione in tutte e 6 le lingue (serve per il Daily, che è lo stesso per tutti).
  bool get inTutteLeLingue => internazionale && lingueGioco.every(haLingua);

  /// Lo stesso enigma nella lingua [l]: parola, indizi, forme e spiegazioni in quella lingua.
  /// Se la traduzione manca resta com'è (di solito italiano): per sapere se si può giocare
  /// in [l] usare [disponibileIn].
  Enigma inLingua(String l) {
    if (l == lingua || !haLingua(l)) return this;
    final x = lingue[l]!;
    final acc = [for (final a in x['accettate'] as List) a.toString().trim().toLowerCase()];
    // la versione attuale resta tra le lingue, così si può tornare indietro
    final tutte = {
      ...lingue,
      lingua: {
        'accettate': {parola, ...forme}.toList(), 'indizi': indizi,
        if (spiegazioni.isNotEmpty) 'spiegazioni': spiegazioni,
        if (spiegazione != null) 'definizione': spiegazione,
      },
    };
    final def = x['definizione'];
    return Enigma(
      id: id, parola: acc.first, indizi: [for (final i in x['indizi'] as List) i.toString()], difficolta: difficolta,
      forme: acc, daily: daily, autore: autore, tema: tema,
      // la definizione di fine partita: quella della lingua, altrimenti l'ultimo indizio (mai l'italiano)
      spiegazione: def is String && def.trim().isNotEmpty ? def : null,
      spiegazioni: [for (final i in x['spiegazioni'] as List? ?? const []) i.toString()],
      portata: portata, motivoPortata: motivoPortata, categoria: categoria, sottocategoria: sottocategoria,
      parolaIt: parolaIt, lingue: tutte, lingua: l,
    );
  }

  /// Copia con indizi (e spiegazioni) nuovi nella lingua [l] (correzioni dell'admin, scritte in italiano):
  /// se l'enigma ora è in un'altra lingua, la correzione va nella sua versione [l] e quella mostrata resta.
  Enigma conIndizi(String l, List<String> nuovi, List<String> nuoveSpiegazioni) {
    if (l == lingua) {
      return copia(indizi: nuovi, spiegazioni: nuoveSpiegazioni);
    }
    final x = Map<String, dynamic>.from(lingue[l] ?? {'accettate': [parola, ...forme]});
    x['indizi'] = nuovi;
    x['spiegazioni'] = nuoveSpiegazioni;
    return copia(lingue: {...lingue, l: x});
  }

  /// Copia con alcuni campi cambiati (le lingue restano sempre).
  Enigma copia({List<String>? indizi, List<String>? spiegazioni, String? portata, String? motivoPortata,
          Map<String, Map<String, dynamic>>? lingue}) =>
      Enigma(
        id: id, parola: parola, indizi: indizi ?? this.indizi, difficolta: difficolta, forme: forme, daily: daily,
        autore: autore, spiegazione: spiegazione, tema: tema, spiegazioni: spiegazioni ?? this.spiegazioni,
        portata: portata ?? this.portata, motivoPortata: motivoPortata ?? this.motivoPortata,
        categoria: categoria, sottocategoria: sottocategoria, parolaIt: parolaIt, lingue: lingue ?? this.lingue, lingua: lingua,
      );


  /// L'ultimo indizio è quasi una definizione: si mostra a fine partita.
  String get definizione => spiegazione ?? (indizi.isEmpty ? '' : indizi.last);

  /// Non limitato dall'admin a una lingua sola. Nelle partite online è il server a scegliere enigmi
  /// che ci sono nelle lingue di tutti i giocatori (eco/lingue_enigma.js).
  bool get internazionale => portata == null || portata == 'internazionale';

  /// Si può giocare in questa lingua? Gli internazionali ovunque, i locali solo nella loro.
  bool giocabileIn(String lingua) => internazionale || portata == lingua;

  static const nomiLingue = {
    'it': 'italiano', 'en': 'inglese', 'es': 'spagnolo', 'pt': 'portoghese', 'fr': 'francese', 'de': 'tedesco',
  };

  /// «🌍 Internazionale» oppure «Solo italiano», «Solo tedesco»...
  String get nomePortata => internazionale ? '🌍 Internazionale' : 'Solo ${nomiLingue[portata] ?? portata}';

  factory Enigma.daJson(Map<String, dynamic> j) {
    final parola = (j['parola'] as String).trim().toLowerCase();
    return Enigma(
      id: (j['id'] ?? 'x-$parola').toString(),
      parola: parola,
      difficolta: (j['difficolta'] as String?) ?? 'normal',
      indizi: [for (final i in j['indizi'] as List) i.toString()],
      forme: {
        parola,
        for (final f in (j['forme'] as List? ?? const []))
          f.toString().toLowerCase()
      }.toList(),
      daily: j['daily'] == true,
      spiegazione: j['definizione'] is String &&
              (j['definizione'] as String).trim().isNotEmpty
          ? j['definizione'] as String
          : null,
      autore: (j['autore'] as String?) ?? 'catalogo',
      tema: j['tema'] as String?,
      spiegazioni: [for (final x in j['spiegazioni'] as List? ?? const []) x.toString()],
      portata: (j['portata'] as String?)?.trim().toLowerCase(),
      motivoPortata: j['motivoPortata'] as String?,
      categoria: j['categoria'] as String?,
      sottocategoria: j['sottocategoria'] as String?,
      parolaIt: (j['parolaIt'] as String?)?.trim().toLowerCase(),
      lingue: {
        for (final e in (j['lingue'] as Map? ?? const {}).entries)
          if (e.value is Map) e.key.toString(): Map<String, dynamic>.from(e.value as Map)
      },
      lingua: (j['lingua'] as String?) ?? 'it',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'parola': parola,
        'difficolta': difficolta,
        'indizi': indizi,
        'forme': forme,
        'daily': daily,
        if (spiegazione != null) 'definizione': spiegazione,
        'autore': autore,
        if (tema != null) 'tema': tema,
        if (spiegazioni.isNotEmpty) 'spiegazioni': spiegazioni,
        if (portata != null) 'portata': portata,
        if (motivoPortata != null) 'motivoPortata': motivoPortata,
        if (categoria != null) 'categoria': categoria,
        if (sottocategoria != null) 'sottocategoria': sottocategoria,
        if (lingue.isNotEmpty) 'lingue': lingue,
        if (parolaIt != null) 'parolaIt': parolaIt,
        if (lingua != 'it') 'lingua': lingua,
      };

  static const nomiDifficolta = {
    'easy': 'Facile',
    'normal': 'Normale',
    'hard': 'Difficile',
    'expert': 'Esperto',
    'legendary': 'Leggendario',
    'mythic': 'Mitico',
    'impossible': 'Impossibile',
  };

  /// Il nome della difficoltà nella lingua del giocatore (null se sconosciuta).
  static String? nomeDifficoltaDi(Object? d) {
    final n = nomiDifficolta[d];
    return n == null ? null : traduciMotore(n, const {});
  }

  String get nomeDifficolta => nomeDifficoltaDi(difficolta) ?? difficolta;
}
