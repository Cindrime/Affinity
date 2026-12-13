import 'aspetto_remoto.dart';
import 'dati.dart';
import 'premi.dart';

/// Cornici delle feste (grafica nuova, lotto 14, 13/12/2026): chi gioca una partita mentre una festa è in
/// corso riceve la sua cornice, per sempre (va tra i posseduti, salvati con l'account).
class CorniciSpeciali {
  /// Feste a data fissa (stesse date di eco/temi_feste.js, ora del telefono): valgono anche se il tema
  /// della Home non è stato preparato. Carnevale e Pasqua cambiano ogni anno: arrivano dai temi del server.
  static const _fisse = <String, (String, String)>{
    'natale': ('12-08', '01-06'),
    'capodanno': ('12-31', '01-01'),
    'sanvalentino': ('02-10', '02-15'),
    'ferragosto': ('08-08', '08-20'),
    'halloween': ('10-25', '11-02'),
  };

  static bool _dentro(DateTime ora, String da, String a) {
    final oggi = ora.month * 100 + ora.day;
    int n(String s) => int.parse(s.substring(0, 2)) * 100 + int.parse(s.substring(3));
    final x = n(da), y = n(a);
    return x <= y ? oggi >= x && oggi <= y : oggi >= x || oggi <= y; // a cavallo di Capodanno
  }

  /// Le feste in corso adesso (id del calendario dei temi: natale, capodanno, sanvalentino…).
  static Set<String> festeInCorso([DateTime? quando]) {
    final ora = quando ?? DateTime.now();
    final out = <String>{
      for (final e in _fisse.entries)
        if (_dentro(ora, e.value.$1, e.value.$2)) e.key,
    };
    for (final t in AspettoRemoto.temi) {
      final dal = DateTime.tryParse('${t['dal'] ?? ''}'), al = DateTime.tryParse('${t['al'] ?? ''}');
      if (dal == null || al == null || ora.isBefore(dal) || !ora.isBefore(al)) continue;
      out.add('${t['id'] ?? ''}'.split('-').first);
    }
    return out;
  }

  /// Dopo ogni partita: la cornice della festa in corso diventa tua. Restituisce le cornici nuove.
  static List<String> dopoPartita(Progressi p, [DateTime? quando]) {
    if (!AspettoRemoto.funzione('cornici_feste')) return const [];
    final nuove = <String>[];
    for (final f in festeInCorso(quando)) {
      final id = corniciFesta[f];
      if (id != null && p.posseduti.add(id)) nuove.add(id);
    }
    return nuove;
  }
}
