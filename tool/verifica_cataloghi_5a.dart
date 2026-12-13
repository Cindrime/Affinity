// Dalla radice, dopo dart pub get in packages/motore_gioco:
// dart --packages=packages/motore_gioco/.dart_tool/package_config.json tool/verifica_cataloghi_5a.dart
import 'dart:convert';
import 'dart:io';

import '../apps/gioco/lib/servizi/versione_catalogo.dart';
import '../packages/motore_gioco/lib/src/catalogo.dart';
import '../packages/motore_gioco/lib/src/coach.dart';

String leggi(String file) =>
    File('apps/gioco/assets/$file.json').readAsStringSync();
Map<String, dynamic> dati(String file) =>
    jsonDecode(leggi(file)) as Map<String, dynamic>;

void controlla(bool ok, String prova) {
  if (!ok) throw StateError(prova);
}

void rifiuta(void Function() prova) {
  try {
    prova();
  } on FormatException {
    return;
  }
  throw StateError('Formato incompatibile accettato');
}

void main() {
  final categorie = dati('dati/categorie');
  controlla(catalogoV1(categorie, verificaVersioneIt: true), 'Categorie');
  controlla(
    !catalogoV1({...categorie, 'versione': 2}, verificaVersioneIt: true),
    'Versioni discordanti',
  );
  controlla(catalogoV1(dati('dati/stagioni')), 'Stagioni');
  final coach = dati('dati/coach_frasi');
  final frasi = CatalogoCoach.da(testiCoach(coach)).tutte.length;
  controlla(frasi > 0, 'Coach senza frasi');
  controlla(
    testiCoach({...coach, 'situazioni': null}).isEmpty,
    'Coach incompleto',
  );
  for (final lingua in ['de', 'en', 'es', 'fr', 'pt']) {
    final m = dati('lingue/$lingua');
    final testi = testiCatalogo(m, lingua);
    controlla(testi.isNotEmpty && !testi.containsKey('@meta'), lingua);
    controlla(testiCatalogo(m, 'it').isEmpty, 'Lingua errata');
    controlla(
      testiCatalogo({...m, '@meta': null}, lingua).isEmpty,
      'Metadati assenti',
    );
  }
  final indice = dati('dati/versioni_cataloghi');
  for (final nome in [
    'enigmi',
    'enigmi_lingue',
    'sinonimi',
    'temi',
    'plurali',
  ]) {
    verificaFormato(indice, '$nome.json');
    final contenuto = jsonDecode(leggi('dati/$nome'));
    controlla(nome == 'plurali' ? contenuto is List : contenuto is Map, nome);
  }
  final catalogo = Catalogo.daJson(
    leggi('dati/enigmi'),
    lingue: leggi('dati/enigmi_lingue'),
  );
  controlla(catalogo.base.isNotEmpty, 'Enigmi vuoti');
  rifiuta(() => verificaFormato(indice, 'mancante.json'));
  for (final v in [null, false, 1.0, '1', 2]) {
    controlla(!catalogoV1({'version': v}), 'Versione non valida');
    controlla(testiCoach({...coach, 'version': v}).isEmpty, 'Versione coach');
    rifiuta(() => verificaFormato({...indice, 'version': v}, 'temi.json'));
    rifiuta(
      () => verificaFormato({
        'version': 1,
        'file': {
          'temi.json': {'version': v},
        },
      }, 'temi.json'),
    );
    rifiuta(() => Catalogo.daJson(jsonEncode({'version': v, 'enigmi': []})));
  }
  print(
    '13 cataloghi verificati, $frasi frasi coach, ${catalogo.base.length} enigmi.',
  );
}
