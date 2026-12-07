/// Lingue di Allusive (dicembre 2026): italiano, inglese, spagnolo, portoghese (Brasile),
/// francese, tedesco.
///
/// Come funziona: nel codice i testi restano scritti in italiano dentro `tr('...')`.
/// L'italiano è anche la chiave: `assets/lingue/en.json` (e le altre) dicono come si dice
/// quella frase nell'altra lingua. Se una frase manca nel file si vede l'italiano, così
/// niente si rompe mentre le traduzioni vengono completate.
///
/// I valori che cambiano si scrivono tra graffe: `tr('Alle {ora}:00', {'ora': 9})`.
/// La lingua si sceglie da sola dal telefono la prima volta (se il telefono è in una
/// lingua che non abbiamo si parte in inglese) e si cambia in Impostazioni → Lingua.
library;

import 'dart:convert';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Element, WidgetsBinding;
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

class Lingua {
  Lingua._();

  /// Le lingue del gioco, nell'ordine in cui si vedono in Impostazioni.
  static const supportate = ['it', 'en', 'es', 'pt', 'fr', 'de'];

  /// Il nome di ogni lingua scritto in quella lingua (si riconosce anche senza capire le altre).
  static const nomi = {
    'it': 'Italiano',
    'en': 'English',
    'es': 'Español',
    'pt': 'Português (Brasil)',
    'fr': 'Français',
    'de': 'Deutsch',
  };

  /// Le lingue ancora in prova: si vedono con «beta» accanto al nome.
  static const beta = {'es', 'pt', 'fr', 'de'};

  static const _chiave = 'allusive-lingua';

  /// La lingua in uso. L'app si ricostruisce quando cambia.
  static final codice = ValueNotifier<String>('it');

  /// Vero se il giocatore l'ha scelta a mano (altrimenti segue il telefono).
  static bool sceltaAMano = false;

  static Map<String, String> _testi = const {};

  static Locale get locale => codice.value == 'pt' ? const Locale('pt', 'BR') : Locale(codice.value);

  static List<Locale> get locali => [for (final c in supportate) c == 'pt' ? const Locale('pt', 'BR') : Locale(c)];

  /// Dalla lingua del telefono a una delle nostre: portoghese di Portogallo → pt (Brasile),
  /// qualsiasi altra lingua che non abbiamo → inglese.
  /// Andrei (7/12/2026): l'app parte nella lingua del telefono, inglese se non è tra le 6;
  /// la scelta a mano nelle Impostazioni vince sempre.
  static const seguiTelefono = true;

  static String daTelefono([List<Locale>? preferite]) {
    final elenco = preferite ?? PlatformDispatcher.instance.locales;
    for (final l in elenco) {
      final c = l.languageCode.toLowerCase();
      if (supportate.contains(c)) return c;
    }
    return 'en';
  }

  /// Da chiamare una volta all'avvio, prima di mostrare testi.
  static Future<void> carica([SharedPreferences? prefs]) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    final salvata = p.getString(_chiave);
    sceltaAMano = salvata != null && supportate.contains(salvata);
    await _usa(sceltaAMano ? salvata! : (seguiTelefono ? daTelefono() : 'it'));
  }

  /// Cambia lingua dalle Impostazioni e la ricorda.
  static Future<void> scegli(String c) async {
    if (!supportate.contains(c)) return;
    final p = await SharedPreferences.getInstance();
    await p.setString(_chiave, c);
    sceltaAMano = true;
    await _usa(c);
  }

  static Future<void> _usa(String c) async {
    _testi = c == 'it' ? const {} : await _leggi(c);
    codice.value = c;
    _ridisegnaTutto();
  }

  /// I testi sono scritti dentro i widget: dopo il cambio si ridisegna ogni schermata
  /// aperta, senza perdere la partita in corso o la pagina in cui si è.
  static void _ridisegnaTutto() {
    final radice = WidgetsBinding.instance.rootElement;
    if (radice == null) return;
    void segna(Element e) {
      e.markNeedsBuild();
      e.visitChildren(segna);
    }
    radice.visitChildren(segna);
  }

  static Future<Map<String, String>> _leggi(String c) async {
    try {
      final m = jsonDecode(await rootBundle.loadString('assets/lingue/$c.json')) as Map<String, dynamic>;
      return {
        for (final e in m.entries)
          if (!e.key.startsWith('@') && e.value is String && (e.value as String).isNotEmpty) e.key: e.value as String
      };
    } catch (_) {
      return const {};
    }
  }

  /// Solo per le prove: imposta i testi senza leggere i file.
  @visibleForTesting
  static void perProve(String c, Map<String, String> testi) {
    _testi = testi;
    codice.value = c;
  }

  static String traduci(String italiano, [Map<String, Object?>? valori]) {
    var s = _testi[italiano] ?? italiano;
    if (valori != null && valori.isNotEmpty) {
      s = s.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) {
        final k = m.group(1)!;
        return valori.containsKey(k) ? '${valori[k]}' : m.group(0)!;
      });
    }
    return s;
  }

  /// Numero con decimali: punto in inglese (21.21), virgola nelle altre lingue (21,21).
  static String decimale(num n, int cifre) {
    final s = n.toStringAsFixed(cifre);
    return codice.value == 'en' ? s : s.replaceAll('.', ',');
  }

  /// Numero con il separatore delle migliaia giusto per la lingua (1.234 / 1,234 / 1 234).
  static String numero(num n) {
    final intero = n.round().abs().toString();
    final sep = switch (codice.value) { 'en' => ',', 'fr' => ' ', _ => '.' };
    final b = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < intero.length; i++) {
      if (i > 0 && (intero.length - i) % 3 == 0) b.write(sep);
      b.write(intero[i]);
    }
    return b.toString();
  }
}

/// Il testo nella lingua del giocatore. Si scrive sempre la frase italiana:
/// `tr('Impostazioni')`, `tr('Hai {n} monete', {'n': monete})`.
String tr(String italiano, [Map<String, Object?>? valori]) => Lingua.traduci(italiano, valori);

/// Singolare o plurale: `trN(n, 'Hai {n} moneta', 'Hai {n} monete')`.
/// Le frasi italiane fanno da chiave anche qui, quindi ogni lingua ha la sua forma.
String trN(num n, String uno, String molti, [Map<String, Object?>? altri]) =>
    Lingua.traduci(n == 1 || (n == 0 && Lingua.codice.value == 'fr') ? uno : molti, {'n': Lingua.numero(n), ...?altri});
