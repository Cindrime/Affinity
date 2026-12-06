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

  /// 'internazionale' se l'enigma esiste e regge in tutte e 6 le lingue, altrimenti il
  /// codice della sola lingua in cui vale ('it', 'en', 'es', 'pt', 'fr', 'de').
  /// Null = non ancora etichettato: oggi vale come internazionale (il gioco è solo in italiano).
  final String? portata;

  /// Il motivo dell'etichetta in una riga (per esempio «in inglese non c'è una parola comune»).
  final String? motivoPortata;

  /// Categoria e sottocategoria scelte da Surrexi (per il catalogo stanno in categorie.json).
  final String? categoria, sottocategoria;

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
  });

  /// L'ultimo indizio è quasi una definizione: si mostra a fine partita.
  String get definizione => spiegazione ?? (indizi.isEmpty ? '' : indizi.last);

  /// Solo gli enigmi internazionali possono uscire in 1v1, tornei e Daily:
  /// così due giocatori di lingue diverse hanno sempre lo stesso enigma.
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

  String get nomeDifficolta => nomiDifficolta[difficolta] ?? difficolta;
}
