import 'dart:convert';
import 'frase_giorno.dart';

Future<List<String>> leggiNovita(
    LetturaPubblica get, String? versione, String lingua) async {
  if (versione == null || versione.trim().isEmpty) return const [];
  try {
    final via =
        Uri(path: '/api/novita', queryParameters: {'versione': versione});
    final r = await get(via.toString());
    if (r.stato != 200) return const [];
    final j = jsonDecode(utf8.decode(r.dati));
    if (j is! Map ||
        j['attivo'] == false ||
        j['errore'] != null ||
        j['novita'] is! List) return const [];
    final elenco = <String>[];
    for (final n in j['novita']) {
      if (n is! Map || n['versione'] != versione || n['testi'] is! Map)
        continue;
      final testo = n['testi'][lingua == 'pt' ? 'pt-BR' : lingua];
      if (testo is String && testo.trim().isNotEmpty) elenco.add(testo.trim());
      if (elenco.length == 5) break;
    }
    return elenco;
  } catch (_) {
    return const [];
  }
}
