import 'frase_giorno.dart';

typedef CasoSettimana = ({String id, String titolo});

Future<CasoSettimana?> casoSettimana(LetturaPubblica get, String lingua) async {
  final j = await contenutoPubblico(get, '/api/caso-settimana', lingua);
  final caso = j?['caso'];
  if (caso is! Map || caso['titoli'] is! Map) return null;
  final id = caso['id'];
  final titolo = caso['titoli'][lingua == 'pt' ? 'pt-BR' : lingua];
  if (id is! String ||
      !RegExp(r'^caso-\d+$').hasMatch(id) ||
      titolo is! String ||
      titolo.trim().isEmpty) return null;
  return (id: id, titolo: titolo.trim());
}
