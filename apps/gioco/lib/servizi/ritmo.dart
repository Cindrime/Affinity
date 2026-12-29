import 'dart:async';
import 'package:flutter/widgets.dart';
import 'qualita_vfx.dart';

/// Un solo orologio per tutte le animazioni d'ambiente (cielo, orbe, ritratti vivi, cornici, aure, stemmi).
///
/// 15/12/2026 (Andrei: «il telefono diventa bollente»): con Impeller ogni battito ridisegna TUTTO lo schermo
/// sulla scheda grafica (sfocature, ombre e sfumature comprese), quindi conta quante volte al secondo si batte.
/// Ora di base 20 al secondo (30 con Ultra/Cinematic), riposo dopo 10 s senza tocchi, e con la grafica Eco
/// l'orologio è fermo del tutto. Numeri regolabili dal server: interruttore «Animazioni leggere»
/// (`funzioni.animazioni_leggere`) e regole `grafica.fps_ambiente` e `grafica.riposo_secondi`.
///
/// Dopo tre secondi di lettura basta un battito lento. Un video da solo non richiede
/// fotogrammi Dart, ma ha comunque bisogno della scadenza per il riposo.
///
/// Si fermano anche dopo [riposo] senza tocchi (il telefono sul tavolo o un giocatore che pensa):
/// ripartono al primo tocco, dal punto in cui si erano fermate.
class Ritmo with WidgetsBindingObserver {
  Ritmo._();
  static final _io = Ritmo._();
  static final _ascoltatori = <({VoidCallback batti, int? limite})>[];
  static List<({VoidCallback batti, int? limite})>? _copia;
  static final _orologio = Stopwatch()..start();
  static final _daUltimoTocco = Stopwatch()..start();
  static Timer? _timer, _scadenzaVideo;
  static int _video = 0;
  static bool _lettura = false;

  /// I lettori nativi disegnano in autonomia. Quando sono gli unici attivi
  /// usiamo una singola scadenza, senza inserire callback vuote nel ciclo.
  static void registraVideo() {
    _video++;
    _aggiorna();
  }

  static void rimuoviVideo() {
    assert(_video > 0);
    _video--;
    _aggiorna();
  }
  static int _periodoUs = 0;

  @visibleForTesting
  static int get battitiAlSecondo => _timer == null ? 0 : (1000000 / _periodoUs).round();
  static bool _inPrimoPiano = true, _pronto = false, _aRiposo = false;
  static int _fpsBase = 20;

  /// Dopo quanto tempo senza tocchi le animazioni d'ambiente si fermano.
  static Duration riposo = const Duration(seconds: 10);

  /// true quando le animazioni d'ambiente possono muoversi: app davanti, non a riposo, grafica non Eco,
  /// «Riduci movimento» spento. Lo usano anche i video degli sfondi, che si fermano con il resto.
  static final sveglio = ValueNotifier<bool>(true);

  /// Imposta battiti al secondo (grafica Standard) e secondi di riposo, dal server.
  static void configura({required int fps, required int riposoSecondi}) {
    _fpsBase = fps.clamp(5, 60);
    riposo = Duration(seconds: riposoSecondi.clamp(3, 600));
    if (_pronto) _aggiorna();
  }

  /// L'app è aperta davanti al giocatore (non in secondo piano, non coperta dal Centro di controllo).
  static bool get inPrimoPiano => _inPrimoPiano;

  /// Da chiamare all'avvio: da lì in poi [inPrimoPiano] segue lo stato dell'app.
  static void avvia() => _aggiorna();

  static final _alTocco = <VoidCallback>[];

  /// Quanto tempo è passato dall'ultimo tocco (la musica si ferma dopo un riposo lungo).
  static Duration get senzaTocchi => _daUltimoTocco.elapsed;

  /// [f] viene chiamata a ogni tocco sullo schermo.
  static void alTocco(VoidCallback f) => _alTocco.add(f);

  /// Da chiamare a ogni tocco sullo schermo: rimette in moto le animazioni se erano a riposo.
  static void tocco() {
    _daUltimoTocco.reset();
    for (final f in _alTocco) {
      f();
    }
    if (_aRiposo || _lettura || _scadenzaVideo != null) {
      _lettura = false;
      _aRiposo = false;
      _aggiorna();
    }
  }

  static double get secondi => _orologio.elapsedMicroseconds / 1e6;

  static int get fps => switch (GraficaVfx.qualita.value) {
        QualitaVfx.ultra || QualitaVfx.cinematic => (_fpsBase * 3 ~/ 2).clamp(5, 60),
        _ => _fpsBase,
      };

  static void aggiungi(VoidCallback f, {int? fpsMassimi}) {
    _ascoltatori.add((batti: f, limite: fpsMassimi));
    _copia = null;
    _aggiorna();
  }

  static void togli(VoidCallback f) {
    final i = _ascoltatori.indexWhere((a) => a.batti == f);
    if (i < 0) return;
    _ascoltatori.removeAt(i);
    _copia = null;
    _aggiorna();
  }

  static void _limita(VoidCallback f, int? limite) {
    final i = _ascoltatori.indexWhere((a) => a.batti == f);
    if (i < 0) return;
    _ascoltatori[i] = (batti: f, limite: limite);
    _copia = null;
    _aggiorna();
  }

  // Saltiamo soltanto i battiti che tutti i cicli avrebbero scartato.
  // A 20 Hz, con soli cicli da 10 e 5 Hz basta un risveglio ogni 100 ms.
  // Con passi incompatibili o un ritratto libero resta il ritmo pieno.
  static int _periodo(int base) {
    final passo = 1000000 ~/ base;
    var multiplo = 0;
    for (final a in _ascoltatori) {
      final limite = a.limite;
      if (limite == null || limite <= 0 || limite >= base) return passo;
      final salti = (CicloRitmo._intervallo(limite) * 1000000 / passo).ceil();
      multiplo = multiplo.gcd(salti);
      if (multiplo <= 1) return passo;
    }
    // Timer tronca i microsecondi. Evita un risveglio appena prima del limite.
    return ((passo * multiplo + 999) ~/ 1000) * 1000;
  }

  static void _aggiorna() {
    if (!_pronto) {
      _pronto = true;
      WidgetsBinding.instance.addObserver(_io);
      final stato = WidgetsBinding.instance.lifecycleState;
      _inPrimoPiano = stato == null || stato == AppLifecycleState.resumed;
      GraficaVfx.qualita.addListener(_aggiorna);
    }
    // «Riduci movimento» di iOS: le animazioni d'ambiente restano ferme (cielo, orbe, ritratti, cornici)
    final ridotto = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    // con la grafica Eco (scelta, o automatica per calore e Risparmio energetico) tutto fermo: anche le
    // cornici, gli stemmi e le aure che prima continuavano a muoversi
    final eco = GraficaVfx.qualita.value == QualitaVfx.eco;
    sveglio.value = _inPrimoPiano && !_aRiposo && !ridotto && !eco;
    final serve = _ascoltatori.isNotEmpty && sveglio.value;
    _scadenzaVideo?.cancel();
    _scadenzaVideo = null;
    if (!serve && _video > 0 && sveglio.value) {
      _scadenzaVideo = Timer(riposo - senzaTocchi, _dormi);
    }
    final obiettivo = serve ? _periodo(_lettura ? fps.clamp(1, 10) : fps) : 0;
    if (!serve || _periodoUs != obiettivo) {
      _timer?.cancel();
      _timer = null;
    }
    // l'orologio delle animazioni si ferma con loro: alla ripresa non fanno salti
    if (serve) {
      _orologio.start();
    } else {
      _orologio.stop();
    }
    if (serve && _timer == null) {
      _periodoUs = obiettivo;
      _timer = Timer.periodic(Duration(microseconds: _periodoUs), (_) {
        final pausa = senzaTocchi;
        if (pausa >= riposo) return _dormi();
        if (!_lettura && pausa >= const Duration(seconds: 3)) {
          _lettura = true;
          _aggiorna();
        }
        final presenti = _copia ??= _ascoltatori.toList(growable: false);
        for (final a in presenti) {
          a.batti();
        }
      });
    }
  }

  static void _dormi() {
    _aRiposo = true;
    _aggiorna();
  }

  @override
  void didChangeAccessibilityFeatures() => _aggiorna();

  @override
  void didChangeAppLifecycleState(AppLifecycleState stato) {
    _inPrimoPiano = stato == AppLifecycleState.resumed;
    // chi riapre l'app la ritrova animata, anche senza toccare
    if (_inPrimoPiano) _daUltimoTocco.reset();
    _lettura = false;
    _aRiposo = false;
    _aggiorna();
  }
}

/// Un'animazione ciclica che batte col [Ritmo]. Si usa al posto di un AnimationController che gira
/// all'infinito: ha gli stessi metodi usati qui (repeat, stop, dispose, isAnimating, duration).
///
/// Con [fpsMassimi] si ridisegna meno spesso del Ritmo comune: serve alle animazioni lentissime
/// (la nebulosa fa un giro in 40 secondi), dove 10 fotogrammi al secondo bastano e a vista non cambia nulla.
class CicloRitmo extends Animation<double> {
  double _durata;
  bool _avantiIndietro = false, _fermo = false, _registrato = false;
  double _valoreFermo = 0, _ultimoBattito = -1;
  int? _fpsMassimi;
  int? get fpsMassimi => _fpsMassimi;
  set fpsMassimi(int? valore) {
    if (_fpsMassimi == valore) return;
    _fpsMassimi = valore;
    if (_registrato) Ritmo._limita(_batti, valore);
  }

  static double _intervallo(int limite) => 1 / limite - .004;
  List<VoidCallback>? _copia;
  final _miei = <VoidCallback>[];

  CicloRitmo(double secondi, {int? fpsMassimi}) : _fpsMassimi = fpsMassimi, _durata = secondi;

  set duration(Duration? d) {
    if (d != null && d.inMicroseconds > 0) _durata = d.inMicroseconds / 1e6;
  }

  bool get isAnimating => !_fermo;

  void repeat({bool reverse = false}) {
    _avantiIndietro = reverse;
    _fermo = false;
    _sincronizza();
  }

  void stop() {
    _valoreFermo = value;
    _fermo = true;
    _sincronizza();
  }

  void dispose() {
    _miei.clear();
    _copia = null;
    _sincronizza();
  }

  @override
  double get value {
    if (_fermo) return _valoreFermo;
    // con avanti e indietro un ciclo completo dura il doppio, come AnimationController.repeat(reverse: true)
    final giro = _avantiIndietro ? _durata * 2 : _durata;
    final v = (Ritmo.secondi / giro) % 1;
    return _avantiIndietro ? 1 - (2 * v - 1).abs() : v;
  }

  @override
  AnimationStatus get status => AnimationStatus.forward;

  void _batti() {
    final limite = fpsMassimi;
    if (limite != null && limite > 0) {
      final ora = Ritmo.secondi;
      // piccolo margine perché i battiti del Ritmo non arrivano mai perfettamente puntuali
      if (_ultimoBattito >= 0 && ora >= _ultimoBattito && ora - _ultimoBattito < _intervallo(limite)) return;
      _ultimoBattito = ora;
    }
    final presenti = _copia ??= _miei.toList(growable: false);
    for (final f in presenti) {
      f();
    }
  }

  void _sincronizza() {
    final serve = _miei.isNotEmpty && !_fermo;
    if (serve && !_registrato) {
      Ritmo.aggiungi(_batti, fpsMassimi: fpsMassimi);
      _registrato = true;
    } else if (!serve && _registrato) {
      Ritmo.togli(_batti);
      _registrato = false;
    }
  }

  @override
  void addListener(VoidCallback listener) {
    _miei.add(listener);
    _copia = null;
    _sincronizza();
  }

  @override
  void removeListener(VoidCallback listener) {
    _miei.remove(listener);
    _copia = null;
    _sincronizza();
  }

  @override
  void addStatusListener(AnimationStatusListener listener) {}

  @override
  void removeStatusListener(AnimationStatusListener listener) {}
}
