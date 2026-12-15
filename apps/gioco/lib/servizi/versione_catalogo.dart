/// Solo per i cataloghi inclusi nell'app. Le aggiunte salvate sono indipendenti.
bool catalogoV1(Map<String, dynamic> dati, {bool verificaVersioneIt = false}) {
  final versione = dati['version'];
  if (versione is! int || versione != 1) return false;
  if (!verificaVersioneIt && !dati.containsKey('versione')) return true;
  final precedente = dati['versione'];
  return precedente is int && precedente == versione;
}

/// I metadati non devono entrare fra i testi mostrati al giocatore.
Map<String, String> testiCatalogo(Map<String, dynamic> dati, String lingua) {
  final meta = dati['@meta'];
  if (meta is! Map<String, dynamic> ||
      !catalogoV1(meta) ||
      meta['lingua'] != lingua) {
    return const {};
  }
  return {
    for (final e in dati.entries)
      if (!e.key.startsWith('@') &&
          e.value is String &&
          (e.value as String).isNotEmpty)
        e.key: e.value as String,
  };
}

Map<String, dynamic> testiCoach(Map<String, dynamic> dati) {
  if (!catalogoV1(dati) ||
      dati['situazioni'] is! Map ||
      dati['interfaccia'] is! Map) {
    return const {};
  }
  return dati;
}

/// Liste e dizionari usati anche da altri lettori mantengono la struttura originale.
void verificaFormato(Object? indice, String nome) {
  if (indice is! Map<String, dynamic> || !catalogoV1(indice)) {
    throw const FormatException('Indice dei cataloghi non supportato');
  }
  final file = indice['file'];
  final voce = file is Map ? file[nome] : null;
  if (voce is! Map<String, dynamic> || !catalogoV1(voce)) {
    throw FormatException('Formato del catalogo non supportato', nome);
  }
}

/// Un tema facoltativo errato non deve apparire nel gioco come testo JSON.
Map<String, String> temiCatalogo(Object? dati) {
  if (dati is! Map<String, dynamic>) return const {};
  final temi = <String, String>{};
  for (final e in dati.entries) {
    final valore = e.value;
    if (e.key.trim().isNotEmpty &&
        valore is String &&
        valore.trim().isNotEmpty) {
      temi[e.key] = valore;
    }
  }
  return temi;
}
