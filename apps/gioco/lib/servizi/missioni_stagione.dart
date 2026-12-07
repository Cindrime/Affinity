import 'package:motore_gioco/motore_gioco.dart';

import 'dati.dart';
import 'stagioni.dart';
import 'contenuti_lingua.dart';
import 'lingua.dart';

/// Una missione della settimana di stagione.
class MissioneStagione {
  final String id, testo;
  final int fatto, serve;
  const MissioneStagione(this.id, this.testo, this.fatto, this.serve);
  bool get completa => fatto >= serve;
}

/// Missioni di stagione (dicembre 2026): 3 a settimana, legate al capitolo della storia.
/// Ognuna completata dà [premio] punti del pass, una volta sola. Il tema della settimana
/// arriva da `tema` del capitolo in stagioni.json, se c'è; altrimenti si sceglie tra i temi
/// più ricchi del catalogo, sempre lo stesso per tutti nella stessa settimana.
class MissioniStagione {
  static const premio = 60;

  static String _chiave() => '${Stagioni.numero()}-${Stagioni.settimana()}';

  static Map<String, dynamic> _stato(Progressi pr) {
    final k = _chiave();
    final x = pr.modi['stagione'];
    if (x is Map && x['sett'] == k) {
      final m = Map<String, dynamic>.from(x);
      pr.modi['stagione'] = m;
      return m;
    }
    final nuovo = <String, dynamic>{'sett': k, 'tema': 0, 'pochi': 0, 'daily': <String>[], 'fatte': <String>[]};
    pr.modi['stagione'] = nuovo;
    return nuovo;
  }

  /// Il tema della settimana.
  static String? tema(Gioco g) {
    final s = Stagioni.storia(Stagioni.numero());
    final i = Stagioni.settimana() - 1;
    final dichiarato = s != null && i < s.capitoli.length ? s.capitoli[i].tema : null;
    if (dichiarato != null && dichiarato.isNotEmpty) return dichiarato;
    final n = <String, int>{};
    for (final e in g.catalogo.liberi) {
      final t = g.temaDi(e);
      if (t != null && t != 'Varie') n[t] = (n[t] ?? 0) + 1;
    }
    final temi = [for (final t in n.keys) if (n[t]! >= 15) t]..sort();
    if (temi.isEmpty) return null;
    return temi[(Stagioni.numero() * 4 + i) * 7 % temi.length];
  }

  static List<MissioneStagione> di(Gioco g) {
    final st = _stato(g.progressi), t = tema(g);
    return [
      if (t != null) MissioneStagione('tema', tr('Trova 5 parole del tema «{t}»', {'t': nomeTema(t)}), (st['tema'] as num).toInt(), 5),
      MissioneStagione('pochi', tr('Trova 3 parole usando al massimo 2 indizi'), (st['pochi'] as num).toInt(), 3),
      MissioneStagione('daily', tr('Gioca il Daily in 4 giorni diversi'), (st['daily'] as List).length, 4),
    ];
  }

  /// Dopo ogni partita: aggiorna le missioni e accredita i punti del pass di quelle appena finite.
  static void partita(Gioco g, Partita p) {
    final pr = g.progressi, st = _stato(pr);
    if (p.risolta && g.temaDi(p.enigma) == tema(g)) st['tema'] = (st['tema'] as num).toInt() + 1;
    if (p.risolta && p.indiziUsati <= 2) st['pochi'] = (st['pochi'] as num).toInt() + 1;
    if (p.modo == Modo.daily) {
      final oggi = Progressi.giorno(DateTime.now());
      final d = [for (final x in st['daily'] as List) x.toString()];
      if (!d.contains(oggi)) st['daily'] = [...d, oggi];
    }
    final fatte = [for (final x in st['fatte'] as List) x.toString()];
    for (final m in di(g)) {
      if (m.completa && !fatte.contains(m.id)) {
        fatte.add(m.id);
        Stagioni.assicura(pr);
        pr.stagionePS += premio;
      }
    }
    st['fatte'] = fatte;
  }
}
