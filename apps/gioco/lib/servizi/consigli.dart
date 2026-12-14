import 'package:shared_preferences/shared_preferences.dart';
import 'frase_giorno.dart';
import 'indirizzo_server.dart';

const _limite = Duration(seconds: 2);

Future<String?> consiglioAvvio(String lingua, {LetturaPubblica? get}) async {
  try {
    return await _leggi(
            lingua,
            get ??
                (via) async {
                  final r = await serverGioco().get(via, attesa: _limite);
                  return (stato: r.statusCode, dati: r.bodyBytes);
                })
        .timeout(_limite);
  } catch (_) {
    return null;
  }
}

Future<String?> _leggi(String lingua, LetturaPubblica get) async {
  final j = await contenutoPubblico(
      (via) => get(via).timeout(_limite), '/api/consigli-caricamento', lingua);
  final elenco = j?['consigli'];
  if (elenco is! List) return null;
  final codice = lingua == 'pt' ? 'pt-BR' : lingua;
  final testi = elenco
      .whereType<Map>()
      .map((v) => v[codice])
      .whereType<String>()
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  if (testi.isEmpty) return null;
  final prefs = await SharedPreferences.getInstance();
  final chiave = 'consigli.indice.$codice';
  final i = (prefs.getInt(chiave) ?? 0) % testi.length;
  await prefs.setInt(chiave, (i + 1) % testi.length);
  return testi[i];
}
