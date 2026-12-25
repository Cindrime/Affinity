import 'diagnostica.dart' show Diagnostica;
import 'dart:convert';
import 'catalogo_categorie_5a.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Categorie e sottocategorie degli enigmi (1/12/2026).
/// Le 390 parole del catalogo sono classificate a mano in assets/dati/categorie.json;
/// gli enigmi di Surrexi portano categoria e sottocategoria scelte da lei.
/// Le sottocategorie nuove approvate dall'admin arrivano da /api/categorie.
class Categorie {
  /// Categoria -> sottocategorie, nell'ordine in cui si mostrano.
  final Map<String, List<String>> tassonomia = {};

  /// Parola del catalogo -> (categoria, sottocategoria).
  final Map<String, (String, String)> parole = {};

  static const _chiave = 'affinity-categorie';

  static Future<Categorie> carica(SharedPreferences prefs) async {
    final c = Categorie();
    try {
      c._leggi(jsonDecode(await rootBundle.loadString('assets/dati/categorie.json', cache: false)) as Map<String, dynamic>);
    } catch (_) { Diagnostica.recuperoLocale('Caricamento delle categorie incluse non riuscito'); }
    try {
      final s = prefs.getString(_chiave);
      if (s != null) {
        final t = leggiTassonomia(jsonDecode(s), locale: true);
        if (t != null) c._unisci(t);
      }
    } catch (_) { /* Si conserva la tassonomia già caricata. */ }
    return c;
  }

  void _leggi(Map<String, dynamic> j) {
    final base = leggiCategorieIncluse(j);
    if (base == null) return;
    tassonomia.addAll(base.tassonomia);
    parole.addAll(base.parole);
  }

  /// Aggiunge le sottocategorie approvate senza rimuovere quelle già presenti.
  void _unisci(Map<String, List<String>> aggiunte) {
    for (final e in aggiunte.entries) {
      final l = tassonomia.putIfAbsent(e.key, () => []);
      for (final s in e.value) {
        if (!l.contains(s)) l.add(s);
      }
    }
  }

  /// Scarica dal server l'elenco aggiornato (sottocategorie nuove approvate).
  Future<void> aggiorna(Future<dynamic> Function(String) get, SharedPreferences prefs) async {
    try {
      final r = await get('/api/categorie?leggero=1');
      if (r.statusCode != 200) return;
      final t = leggiTassonomia(jsonDecode(utf8.decode(r.bodyBytes as List<int>)));
      if (t == null || t.isEmpty) return;
      _unisci(t);
      await prefs.setString(_chiave, jsonEncode({'version': 1, 'tassonomia': t}));
    } catch (_) { /* Si conserva la tassonomia già caricata. */ }
  }

  /// Categoria e sottocategoria di un enigma: quelle scelte da Surrexi, altrimenti quelle del catalogo.
  (String, String)? di(Enigma e) {
    final c = e.categoria, s = e.sottocategoria;
    if (c != null && c.isNotEmpty && s != null && s.isNotEmpty) return (c, s);
    return parole[e.parolaItaliana];
  }

  bool corrisponde(Enigma e, String? categoria, String? sottocategoria) {
    if (categoria == null) return true;
    final x = di(e);
    if (x == null || x.$1 != categoria) return false;
    return sottocategoria == null || x.$2 == sottocategoria;
  }

  static IconData icona(String categoria) => switch (categoria) {
        'Geografia' => Icons.public,
        'Storia' => Icons.account_balance_outlined,
        'Arte e cultura' => Icons.palette_outlined,
        'Scienza' => Icons.science_outlined,
        'Natura' => Icons.eco_outlined,
        'Cibo e cucina' => Icons.restaurant_outlined,
        'Casa e oggetti' => Icons.chair_outlined,
        'Tecnologia' => Icons.memory_outlined,
        'Trasporti e viaggi' => Icons.flight_takeoff,
        'Sport e giochi' => Icons.sports_soccer_outlined,
        'Persone e mestieri' => Icons.badge_outlined,
        'Mente ed emozioni' => Icons.psychology_outlined,
        _ => Icons.category_outlined,
      };
}
