import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'aspetto_remoto.dart';

/// Temi delle feste della Home (dicembre 2026): Natale, Capodanno, San Valentino, Carnevale, Pasqua,
/// Ferragosto, Halloween. Li prepara il server da solo (eco/temi_feste.js: immagini fatte da FLUX sul pod
/// di Mira, con i controlli) e li manda col manifesto di «Modifica aspetto». Qui il gioco sceglie quello
/// in corso e lo applica: sfondo e orbe della Home, medaglioni dei tre pulsanti rotondi, luce colorata
/// e particelle (neve, coriandoli...). Quando la festa finisce torna tutto com'era, senza nuove build.
///
/// Le scelte del giocatore vincono sempre: uno sfondo o un orbe comprato nel negozio resta il suo, e
/// dalle impostazioni i temi si possono spegnere.
class TemaFesta {
  final String id, nome, effetto;
  final DateTime dal, al;
  final int priorita;
  final Color luce, accento, colorePartic;
  final Map<String, String> _immagini;
  const TemaFesta._(this.id, this.nome, this.effetto, this.dal, this.al, this.priorita, this.luce, this.accento, this.colorePartic, this._immagini);

  static const chiave = 'affinity-temi-feste';
  static final acceso = ValueNotifier(true);
  static SharedPreferences? _prefs;

  static void carica(SharedPreferences p) {
    _prefs = p;
    // le feste le accende il server da solo (Andrei, 13/12/2026: niente interruttore per il giocatore);
    // un «spento» salvato da una build vecchia non vale più
    acceso.value = true;
  }

  static Future<void> imposta(bool v) async {
    acceso.value = v;
    await _prefs?.setBool(chiave, v);
    AspettoRemoto.versione.value++;
  }

  /// Per le prove (anteprime): forza un tema, ignorando data e server.
  @visibleForTesting
  static TemaFesta? prova;

  /// Percorso «finto» con cui l'immagine del tema passa dal bundle (così Image.asset funziona).
  static String percorso(String id, String posto) => 'assets/remoti/tema_${id}_$posto.jpg';

  /// Le immagini dei temi da scaricare: percorso finto → impronta.
  static Map<String, String> immaginiDa(Map<String, dynamic> manifesto) {
    final out = <String, String>{};
    final temi = manifesto['temi'];
    if (temi is! List) return out;
    for (final t in temi) {
      if (t is! Map || t['immagini'] is! Map) continue;
      for (final e in (t['immagini'] as Map).entries) {
        out[percorso('${t['id']}', '${e.key}')] = '${e.value}';
      }
    }
    return out;
  }

  /// Il tema in corso adesso (null = Home di sempre).
  static TemaFesta? get attivo {
    if (prova != null) return prova;
    if (!acceso.value) return null;
    final ora = DateTime.now();
    TemaFesta? migliore;
    for (final t in AspettoRemoto.temi) {
      final x = _da(t);
      if (x == null || ora.isBefore(x.dal) || !ora.isBefore(x.al)) continue;
      if (migliore == null || x.priorita > migliore.priorita) migliore = x;
    }
    return migliore;
  }

  static Color _colore(Object? v, Color altrimenti) {
    final s = '${v ?? ''}'.replaceFirst('#', '');
    final n = int.tryParse(s, radix: 16);
    if (n == null || (s.length != 6 && s.length != 8)) return altrimenti;
    return Color(s.length == 6 ? 0xFF000000 | n : n);
  }

  static TemaFesta? _da(Map<String, dynamic> t) {
    final dal = DateTime.tryParse('${t['dal'] ?? ''}'), al = DateTime.tryParse('${t['al'] ?? ''}');
    if (dal == null || al == null) return null;
    final id = '${t['id'] ?? ''}';
    final eff = t['effetto'] is Map ? Map<String, dynamic>.from(t['effetto'] as Map) : const <String, dynamic>{};
    final imm = t['immagini'] is Map ? (t['immagini'] as Map).map((k, v) => MapEntry('$k', percorso(id, '$k'))) : <String, String>{};
    return TemaFesta._(id, '${t['nome'] ?? ''}', '${eff['tipo'] ?? ''}', dal.toLocal(), al.toLocal(), (t['priorita'] as num? ?? 0).toInt(),
        _colore(t['luce'], const Color(0xFFE9C88D)), _colore(t['accento'], const Color(0xFFE9C88D)), _colore(eff['colore'], const Color(0xFFFFFFFF)), imm);
  }

  /// Costruttore per le prove e le anteprime.
  @visibleForTesting
  factory TemaFesta.diProva({required String id, String nome = '', String effetto = 'neve', Color luce = const Color(0xFFE0434F),
          Color accento = const Color(0xFFF2C879), Color colorePartic = const Color(0xFFEAF6FF), Map<String, String> immagini = const {}}) =>
      TemaFesta._(id, nome, effetto, DateTime(2000), DateTime(2100), 10, luce, accento, colorePartic, immagini);

  /// L'immagine del tema per quel posto (es. «scena_osservatorio»), solo se è arrivata davvero.
  String? immagine(String posto) {
    final b = _inApp(posto);
    if (b != null) return b;
    final p = _immagini[posto];
    return p != null && AspettoRemoto.immagine(p) != null ? p : null;
  }

  /// Grafica fatta a mano e già dentro l'app (assets/grafica/temi), per le feste che l'hanno: vince su quella
  /// preparata dal server, che resta come ripiego per i posti che mancano.
  static const _graficaInApp = <String, Map<String, String>>{
    'natale': {
      'scena_osservatorio': 'home_natale.jpg', 'scena_anfiteatro': 'natale_anfiteatro.jpg',
      'medaglione_competizioni': 'natale_medaglione_competizioni.png', 'medaglione_solo': 'natale_medaglione_solo.png',
      'medaglione_party': 'natale_medaglione_party.png',
    },
    'capodanno': {
      'scena_osservatorio': 'capodanno_home.jpg', 'scena_anfiteatro': 'capodanno_anfiteatro.jpg',
      'medaglione_competizioni': 'capodanno_medaglione_competizioni.png', 'medaglione_solo': 'capodanno_medaglione_solo.png',
      'medaglione_party': 'capodanno_medaglione_party.png',
    },
    // grafica nuova (dicembre 2026): tutte le feste dell'anno
    'sanvalentino': {
      'scena_osservatorio': 'san_valentino_home.jpg', 'scena_anfiteatro': 'san_valentino_anfiteatro.jpg',
      'medaglione_competizioni': 'san_valentino_medaglione_competizioni.png', 'medaglione_solo': 'san_valentino_medaglione_solo.png',
      'medaglione_party': 'san_valentino_medaglione_party.png',
    },
    'carnevale': {
      'scena_osservatorio': 'carnevale_home.jpg', 'scena_anfiteatro': 'carnevale_anfiteatro.jpg',
      'medaglione_competizioni': 'carnevale_medaglione_competizioni.png', 'medaglione_solo': 'carnevale_medaglione_solo.png',
      'medaglione_party': 'carnevale_medaglione_party.png',
    },
    'pasqua': {
      'scena_osservatorio': 'pasqua_home.jpg', 'scena_anfiteatro': 'pasqua_anfiteatro.jpg',
      'medaglione_competizioni': 'pasqua_medaglione_competizioni.png', 'medaglione_solo': 'pasqua_medaglione_solo.png',
      'medaglione_party': 'pasqua_medaglione_party.png',
    },
    'ferragosto': {
      'scena_osservatorio': 'ferragosto_home.jpg', 'scena_anfiteatro': 'ferragosto_anfiteatro.jpg',
      'medaglione_competizioni': 'ferragosto_medaglione_competizioni.png', 'medaglione_solo': 'ferragosto_medaglione_solo.png',
      'medaglione_party': 'ferragosto_medaglione_party.png',
    },
    'halloween': {
      'scena_osservatorio': 'halloween_home.jpg', 'scena_anfiteatro': 'halloween_anfiteatro.jpg',
      'medaglione_competizioni': 'halloween_medaglione_competizioni.png', 'medaglione_solo': 'halloween_medaglione_solo.png',
      'medaglione_party': 'halloween_medaglione_party.png',
    },
  };

  String? _inApp(String posto) {
    final f = _graficaInApp[id.split('-').first]?[posto];
    return f == null ? null : 'assets/grafica/temi/$f';
  }

  /// Scena della Home: quella del tema, se c'è, altrimenti l'originale.
  static String scena(String nome, String originale) => attivo?.immagine('scena_$nome') ?? originale;

  /// Medaglione al posto dell'incisione di uno dei tre pulsanti rotondi (null = incisione di sempre).
  static String? medaglione(String nome) => attivo?.immagine('medaglione_$nome');
}
