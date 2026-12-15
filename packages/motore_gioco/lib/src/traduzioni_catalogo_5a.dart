import 'dart:convert';
import 'dart:developer' as developer;

const _lingue = ['en', 'es', 'pt', 'fr', 'de'];

bool _testi(Object? dati, {int? quanti}) =>
    dati is List &&
    dati.isNotEmpty &&
    (quanti == null || dati.length == quanti) &&
    dati.every((s) => s is String && s.trim().isNotEmpty);

bool _valida(Object? riga) {
  if (riga is! Map<String, dynamic> ||
      !const ['internazionale', 'it', ..._lingue].contains(riga['portata']) ||
      (riga['motivoPortata'] != null && riga['motivoPortata'] is! String) ||
      riga.keys.any(
        (k) => !const ['lingue', 'portata', 'motivoPortata'].contains(k),
      )) {
    return false;
  }
  final lingue = riga['lingue'];
  if (lingue is! Map || lingue.length != _lingue.length) return false;
  return _lingue.every((codice) {
    final t = lingue[codice];
    return t is Map &&
        _testi(t['accettate']) &&
        _testi(t['indizi'], quanti: 5) &&
        (!t.containsKey('spiegazioni') || _testi(t['spiegazioni'], quanti: 5));
  });
}

/// Un solo avviso per caricamento, senza testi o soluzioni.
Map<String, dynamic> leggiTraduzioni(
  String testo, {
  void Function(String)? avvisa,
}) {
  final valide = <String, dynamic>{};
  var errore = false;
  try {
    final dati = jsonDecode(testo);
    if (dati is Map<String, dynamic> && dati.isNotEmpty) {
      for (final voce in dati.entries) {
        if (_valida(voce.value)) {
          valide[voce.key] = voce.value;
        } else {
          errore = true;
        }
      }
    } else {
      errore = true;
    }
  } on FormatException {
    errore = true;
  }
  if (errore) (avvisa ?? developer.log)('enigmi_lingue.json incompatibile');
  return valide;
}
