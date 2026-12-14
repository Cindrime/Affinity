import 'frase_giorno.dart';

Future<String?> parolaSettimana(LetturaPubblica get, String lingua) async {
  final j = await contenutoPubblico(get, '/api/parola-settimana', lingua);
  final parola = j?['parola'];
  if (j?['attivo'] != true ||
      j?['version'] != 1 ||
      parola is! String ||
      parola.trim().isEmpty) return null;
  return parola.trim();
}
