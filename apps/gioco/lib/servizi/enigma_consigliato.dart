import 'frase_giorno.dart';

Future<String?> enigmaConsigliato(
    LetturaPubblica get, String lingua, DateTime ora) async {
  final j = await contenutoPubblico(get, '/api/enigma-consigliato', lingua);
  if (j == null ||
      j['attivo'] != true ||
      j['version'] != 1 ||
      j['giorno'] != dataRoma(ora)) return null;
  final id = j['id'];
  return id is String && id.trim().isNotEmpty ? id : null;
}
