import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'lingua.dart';

/// Solo impostazioni visive: non modifica il salvataggio dei progressi.
enum QualitaVfx { eco, standard, ultra, cinematic }

class GraficaVfx {
  static const chiave = 'affinity-qualita-vfx';

  /// La grafica scelta dal giocatore nelle impostazioni.
  static final scelta = ValueNotifier(QualitaVfx.standard);

  /// La grafica usata davvero dal gioco. Di solito è [scelta], ma diventa Eco da sola quando l'iPhone
  /// è in Risparmio energetico o si sta scaldando, e torna alla scelta appena passa.
  static final qualita = ValueNotifier(QualitaVfx.standard);

  /// Perché in questo momento la grafica è più leggera di quella scelta (null se non lo è).
  static final protezione = ValueNotifier<String?>(null);

  /// Solo le scene WebGL si fermano a batteria bassa, senza cambiare
  /// la scelta grafica o indicare che sia attivo il Risparmio di sistema.
  static final riserva = ValueNotifier<bool>(false);

  /// Interruttore admin «Protezione dal calore» (`funzioni.risparmio_calore`, acceso di default):
  /// acceso = appena iOS dice che il telefono è tiepido la grafica passa subito a Eco (animazioni
  /// d'ambiente ferme), invece di aspettare che sia caldo. Lo imposta main.dart dal manifesto del server.
  static final tiepidoEco = ValueNotifier<bool>(true);

  static SharedPreferences? _prefs;
  static bool _risparmio = false, _ascolto = false, _ascoltoTiepido = false;
  static int _calore = 0; // stato termico di iOS: 0 normale, 1 tiepido, 2 caldo, 3 critico
  static const _canale = MethodChannel('allusive/calore');

  static void carica(SharedPreferences prefs) {
    _prefs = prefs;
    final nome = prefs.getString(chiave);
    scelta.value = QualitaVfx.values.firstWhere((q) => q.name == nome,
        orElse: () => QualitaVfx.standard);
    _ricalcola();
    _ascoltaCalore();
  }

  static Future<void> imposta(QualitaVfx q) async {
    scelta.value = q;
    _ricalcola();
    await _prefs?.setString(chiave, q.name);
  }

  static int particelle(QualitaVfx q) => switch (q) {
    QualitaVfx.eco => 0, QualitaVfx.standard => 32,
    QualitaVfx.ultra => 64, QualitaVfx.cinematic => 100,
  };

  static void _ricalcola() {
    if (!_ascoltoTiepido) {
      _ascoltoTiepido = true;
      tiepidoEco.addListener(_ricalcola);
    }
    final s = scelta.value;
    var q = s;
    String? motivo;
    if (_risparmio) {
      q = QualitaVfx.eco;
      motivo = tr('il Risparmio energetico è attivo');
    } else if (_calore >= 2) {
      q = QualitaVfx.eco;
      motivo = tr('il telefono è caldo');
    } else if (_calore == 1 && tiepidoEco.value) {
      // 13/12/2026 (Andrei: «si sta surriscaldando l'iPhone»): già da tiepido si ferma tutto,
      // prima di arrivare a caldo; torna alla grafica scelta appena iOS dice che è di nuovo normale
      q = QualitaVfx.eco;
      motivo = tr('il telefono si sta scaldando');
    } else if (_calore == 1 && s.index > QualitaVfx.standard.index) {
      q = QualitaVfx.standard;
      motivo = tr('il telefono si sta scaldando');
    }
    if (q.index > s.index) q = s; // mai più pesante della scelta del giocatore
    protezione.value = q == s ? null : motivo;
    qualita.value = q;
  }

  /// Chiede a iOS se il telefono è in Risparmio energetico o caldo, e resta in ascolto dei cambi.
  /// Su web e Android il canale non c'è: resta tutto com'è.
  static int _versioneStato = 0;

  static void _ascoltaCalore() {
    if (kIsWeb || _ascolto || defaultTargetPlatform != TargetPlatform.iOS) return;
    _ascolto = true;
    _canale.setMethodCallHandler((chiamata) async {
      if (chiamata.method == 'cambiato') _leggi(chiamata.arguments);
    });
    // Durante la sospensione alcune notifiche di sistema possono andare perse.
    WidgetsBinding.instance.addObserver(_RipresaTermica());
    _verificaStato();
  }

  static Future<void> _verificaStato() async {
    final versione = ++_versioneStato;
    try {
      final dati = await _canale.invokeMethod<Object?>('stato');
      // Una notifica più recente prevale anche se la risposta arriva dopo.
      if (versione == _versioneStato) _leggi(dati);
    } catch (_) {
      // nessun sensore disponibile su questo dispositivo
    }
  }

  static void _leggi(Object? dati) {
    if (dati is! Map) return;
    final c = dati['termico'];
    final risparmio = dati['risparmio'];
    if (c is! int || c < 0 || c > 3 || risparmio is! bool) return;
    _versioneStato++;
    riserva.value = dati['riserva'] == true;
    _risparmio = risparmio;
    _calore = c;
    _ricalcola();
  }

  /// Solo per le prove automatiche.
  @visibleForTesting
  static void simula({bool risparmio = false, int calore = 0, bool batteriaBassa = false}) =>
      _leggi({'risparmio': risparmio, 'termico': calore, 'riserva': batteriaBassa});
}

class _RipresaTermica with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState stato) {
    if (stato == AppLifecycleState.resumed) GraficaVfx._verificaStato();
  }
}
