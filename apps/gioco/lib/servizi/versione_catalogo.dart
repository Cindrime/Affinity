/// Solo per i cataloghi inclusi nell'app. Le aggiunte salvate sono indipendenti.
bool catalogoV1(Map<String, dynamic> dati, {bool verificaVersioneIt = false}) {
  final versione = dati['version'];
  if (versione is! int || versione != 1) return false;
  if (!verificaVersioneIt) return true;
  final precedente = dati['versione'];
  return precedente is int && precedente == versione;
}
