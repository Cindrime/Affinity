const _uno = {
  'it':['Risolvi {n} caso Detective','Gioca {n} torneo'],
  'en':['Solve {n} Detective case','Play {n} tournament'],
  'es':['Resuelve {n} caso Detective','Juega {n} torneo'],
  'fr':['Résous {n} enquête Détective','Joue {n} tournoi'],
  'de':['Löse {n} Detektivfall','Spiele {n} Turnier'],
  'pt':['Resolva {n} caso Detective','Jogue {n} torneio'],
};

String? testoBadge(String lingua, String chiave, Object? numero) {
  if (lingua == 'pt' && chiave == 'Maestro dei sinonimi') return 'Mestre dos sinônimos';
  if (numero != 1 && numero != '1') return null;
  if (chiave == 'Risolvi {n} casi Detective') return _uno[lingua]?[0];
  if (chiave == 'Gioca {n} tornei') return _uno[lingua]?[1];
  return null;
}
