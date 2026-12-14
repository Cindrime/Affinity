import 'versione_catalogo.dart';

bool _testo(Object? valore) => valore is String && valore.trim().isNotEmpty;

/// Prepara il calendario completo prima di sostituire quello in uso.
({DateTime inizio, int durata, List<T> storie})? calendarioStagioni<T>(
  Object? dati,
  T Function(Map<String, dynamic>) leggiStoria,
) {
  if (dati is! Map<String, dynamic> || !catalogoV1(dati)) return null;
  final data = dati['inizio'];
  final giorni = dati['giorni'];
  final stagioni = dati['stagioni'];
  if (data is! String ||
      !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(data) ||
      giorni is! int ||
      giorni <= 0 ||
      stagioni is! List ||
      stagioni.isEmpty) {
    return null;
  }
  // DateTime normalizza anche date impossibili, come il 31 febbraio.
  final inizio = DateTime.tryParse(data);
  if (inizio == null || inizio.toIso8601String().split('T').first != data) {
    return null;
  }
  final storie = <T>[];
  for (final s in stagioni) {
    if (s is! Map<String, dynamic> || !_testo(s['titolo'])) return null;
    final capitoli = s['capitoli'];
    if (capitoli is! List || capitoli.isEmpty) return null;
    for (final c in capitoli) {
      if (c is! Map || !_testo(c['titolo']) || !_testo(c['testo'])) return null;
    }
    storie.add(leggiStoria(s));
  }
  return (inizio: inizio, durata: giorni, storie: storie);
}
