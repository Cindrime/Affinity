import 'versione_catalogo.dart';

bool _testo(Object? s) => s is String && s.trim().isNotEmpty;

/// Le vecchie copie sul telefono contenevano soltanto la tassonomia.
/// Senza il catalogo di base il server può ancora inviare le aggiunte approvate.
Map<String, List<String>>? leggiTassonomia(
  Object? dati, {
  bool locale = false,
}) {
  if (dati is! Map<String, dynamic>) return null;
  if (dati.containsKey('version')) {
    if (!catalogoV1(dati)) return null;
  } else if (dati.containsKey('versione')) {
    final v = dati['versione'];
    if (v is! int || v != 1) return null;
  } else if (locale
      ? dati.length != 1
      : dati['conteggi'] is! Map ||
            dati['proposte'] is! int ||
            dati['senzaCategoria'] is! int) {
    return null;
  }
  final t = dati['tassonomia'];
  if (t is! Map<String, dynamic>) return null;
  final esito = <String, List<String>>{};
  for (final e in t.entries) {
    final v = e.value;
    if (!_testo(e.key) || v is! List || !v.every(_testo)) return null;
    esito[e.key] = List<String>.from(v);
  }
  return esito;
}

({Map<String, List<String>> tassonomia, Map<String, (String, String)> parole})?
leggiCategorieIncluse(Map<String, dynamic> dati) {
  if (!catalogoV1(dati, verificaVersioneIt: true)) return null;
  final t = leggiTassonomia(dati);
  final voci = dati['parole'];
  if (t == null || t.isEmpty || voci is! Map<String, dynamic> || voci.isEmpty)
    return null;
  final parole = <String, (String, String)>{};
  for (final e in voci.entries) {
    final v = e.value;
    if (!_testo(e.key) ||
        v is! List ||
        v.length != 2 ||
        !v.every(_testo) ||
        t[v[0]]?.contains(v[1]) != true)
      return null;
    parole[e.key] = (v[0] as String, v[1] as String);
  }
  return (tassonomia: t, parole: parole);
}
