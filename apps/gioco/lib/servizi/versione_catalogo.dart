/// Solo per i cataloghi inclusi nell'app. Le aggiunte salvate sono indipendenti.
bool catalogoV1(Map<String, dynamic> dati, {bool verificaVersioneIt = false}) {
  final versione = dati['version'];
  if (versione is! int || versione != 1) return false;
  if (!verificaVersioneIt) return true;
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
void verificaFormato(Map<String, dynamic> indice, String nome) {
  final file = indice['file'];
  final voce = file is Map ? file[nome] : null;
  if (!catalogoV1(indice) ||
      voce is! Map<String, dynamic> ||
      !catalogoV1(voce)) {
    throw FormatException('Formato del catalogo non supportato', nome);
  }
}
