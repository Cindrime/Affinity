import 'frase_giorno.dart';

typedef ModalitaSettimana = ({String id, String testo});

Future<ModalitaSettimana?> modalitaSettimana(
    LetturaPubblica get, String lingua) async {
  final j = await contenutoPubblico(get, '/api/modalita-settimana', lingua);
  if (j == null || j['attivo'] != true || j['version'] != 1) return null;
  final id = j['modalita'];
  final testo = j['testo'];
  if (id is! String ||
      !const {'daily', 'detective', 'solo', 'party'}.contains(id) ||
      testo is! String ||
      testo.trim().isEmpty) return null;
  return (id: id, testo: testo.trim());
}
