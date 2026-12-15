import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'aspetto_remoto.dart';
import 'musica_remota.dart';
import 'ritmo.dart';

/// Idea 96 e 76: suoni, vibrazioni e musica ambient, ognuno disattivabile dal profilo.
/// La musica dentro l'app ha due strati (calmo e caldo): più ti avvicini alla parola, più si sente quello caldo.
/// Se il server manda dei brani (eco/musica.js) suonano quelli, in fila con dissolvenza.
class Effetti {
  static SharedPreferences? _p;
  static bool suoni = true, vibrazioni = true, musica = true;

  /// Nelle prove automatiche non c'è audio.
  static final bool _prova = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  static final _voci = List<AudioPlayer?>.filled(2, null);
  static int _voce = 0;
  static final _varianti = <String, int>{};
  static final _casuale = math.Random();
  static AudioPlayer? _calma, _calda;
  static Future<void> _operazioneMusica = Future.value();
  static double _mix = 0, _obiettivo = 0;
  static int _transizione = 0;
  static bool _inVista = true, _riposoLungo = false, _caldaSospesa = false;
  static Timer? _guardiaRiposo;

  /// La musica suona: app davanti e giocatore presente. 15/12/2026 (telefono bollente): dopo
  /// `musica.pausa_riposo_secondi` (180) senza tocchi la musica si mette in pausa e riparte al primo tocco
  /// (prima i due lettori giravano anche col telefono dimenticato sul tavolo); 0 = mai.
  static bool get _visibile => _inVista && !_riposoLungo;
  static bool _musicaAccesa = false, _sbloccoInPrimoPiano = false;
  static AppLifecycleListener? _ciclo;

  static void carica(SharedPreferences p) {
    _p = p;
    suoni = p.getBool('affinity-suoni') ?? true;
    vibrazioni = p.getBool('affinity-vibrazioni') ?? true;
    musica = p.getBool('affinity-musica') ?? true; // accesa di default (13/12/2026, regola di Andrei: funzioni nuove accese)
  }

  static Future<void> imposta({bool? suoni, bool? vibrazioni, bool? musica}) async {
    if (suoni != null) Effetti.suoni = suoni;
    if (vibrazioni != null) Effetti.vibrazioni = vibrazioni;
    if (musica != null) {
      Effetti.musica = musica;
      musica ? await avviaMusica() : await fermaMusica();
    }
    await _p?.setBool('affinity-suoni', Effetti.suoni);
    await _p?.setBool('affinity-vibrazioni', Effetti.vibrazioni);
    await _p?.setBool('affinity-musica', Effetti.musica);
  }

  /// forza: 0 selezione, 1 leggera, 2 media, 3 forte.
  static void vibra([int forza = 2]) {
    if (!vibrazioni) return;
    switch (forza) {
      case 0:
        HapticFeedback.selectionClick();
      case 1:
        HapticFeedback.lightImpact();
      case 3:
        HapticFeedback.heavyImpact();
      default:
        HapticFeedback.mediumImpact();
    }
  }

  /// Da questa affinità in su un tentativo è «caldo» (come l'etichetta Caldo
  /// dell'anello): suono «vicino» e vibrazione media. Sotto è «freddo».
  static const double sogliaCaldo = 60;

  /// Vibrazione graduata dei tentativi: leggera se sei lontano, media se sei
  /// vicino. La soluzione usa [vibraSoluzione].
  static int forzaTentativo(double percentuale) => percentuale >= sogliaCaldo ? 2 : 1;

  /// Suono e vibrazione di un tentativo valido, con la stessa soglia.
  static void tentativo(double percentuale) {
    if (percentuale >= sogliaCaldo) {
      // vicino: doppio colpetto medio, ben diverso dal tocco leggero del «lontano»
      vibra(2);
      Timer(const Duration(milliseconds: 120), () => vibra(2));
    } else {
      vibra(1);
    }
    suono(percentuale >= sogliaCaldo ? 'vicino' : 'freddo');
  }

  /// Parola trovata: tre colpi forti, così non si confonde con il doppio colpetto «vicino».
  static void vibraSoluzione() {
    if (!vibrazioni) return;
    vibra(3);
    Timer(const Duration(milliseconds: 140), () => vibra(3));
    Timer(const Duration(milliseconds: 280), () => vibra(3));
  }

  /// Fa sentire in fila i tre livelli (leggera, media, soluzione) quando si
  /// accende l'interruttore nelle impostazioni.
  static void provaVibrazioni() {
    vibra(1);
    Timer(const Duration(milliseconds: 450), () => vibra(2));
    Timer(const Duration(milliseconds: 570), () => vibra(2));
    Timer(const Duration(milliseconds: 1100), vibraSoluzione);
  }

  /// Nomi: tocco, freddo, vicino, trovata, moneta, persa.
  static Future<void> suono(String nome) async {
    if (!suoni || _prova) return;
    try {
      var file = nome;
      if (const {'freddo', 'vicino', 'tocco'}.contains(nome)) {
        final precedente = _varianti[nome];
        final indice = precedente == null ? 0 : (precedente + 1 + _casuale.nextInt(2)) % 3;
        _varianti[nome] = indice;
        if (indice != 0) file = '${nome}_${indice + 1}';
      }
      final i = _voce++ % _voci.length;
      final player = _voci[i] ??= AudioPlayer();
      await player.stop();
      if (suoni) await player.play(AssetSource('suoni/$file.mp3'), volume: .7);
    } catch (_) { /* Un effetto audio mancante non interrompe la partita. */ }
  }

  /// Accende la musica: i brani del server se ce ne sono già sul telefono (eco/musica.js, [MusicaRemota]),
  /// altrimenti i due strati dentro l'app. Su iPhone rispetta il tasto silenzioso.
  static Future<void> avviaMusica() {
    if (!musica || _prova) return Future.value();
    _ascoltaManifesto();
    return _operazioneMusica = _operazioneMusica.then((_) async {
      if (!musica || _musicaAccesa) return;
      _ciclo ??= AppLifecycleListener(
        onHide: () => _visibilita(false),
        onShow: () => _visibilita(true),
      );
      await _contestoAudio();
      if (!_remotoFallito && await MusicaRemota.haPronti()) {
        if (await _avviaRemota()) return;
        _remotoFallito = true; // file rotto o lettore che non parte: per questa volta resta la musica dell'app
      }
      _modoRemoto = false;
      unawaited(_preparaRemota());
      final calma = _calma ??= AudioPlayer(), calda = _calda ??= AudioPlayer();
      try {
        await Future.wait([calma.setReleaseMode(ReleaseMode.loop), calda.setReleaseMode(ReleaseMode.loop)]);
        await Future.wait([
          calma.setSource(AssetSource('suoni/musica_calma.mp3')),
          calda.setSource(AssetSource('suoni/musica_calda.mp3')),
        ]);
        if (!musica) return;
        _mix = _obiettivo;
        await _volumi();
        _musicaAccesa = true;
        _caldaSospesa = _mix <= 0;
        if (_visibile) await Future.wait([calma.resume(), if (!_caldaSospesa) calda.resume()]);
        _sorvegliaRiposo();
      } catch (_) {
        _musicaAccesa = false;
        try { await Future.wait([calma.stop(), calda.stop()]); } catch (_) { /* I lettori potrebbero essere già fermi. */ }
      }
    });
  }

  // ---- musica dal server: due «piatti» che si passano il testimone con una dissolvenza
  static final _piatti = List<AudioPlayer?>.filled(2, null);
  static final _livelli = [0.0, 0.0];
  static int _corrente = 0, _giro = 0;
  static bool _modoRemoto = false, _incrocio = false, _ascolto = false, _contesto = false, _remotoFallito = false;
  static Timer? _orologio;
  static final _coda = <String>[];
  static String? _ultimo;
  static const _dissolvenza = Duration(seconds: 4);
  static const _passoControllo = Duration(seconds: 2);

  /// iPhone: la musica (e i suoni) seguono il tasto silenzioso e non fermano la musica di altre app.
  static Future<void> _contestoAudio() async {
    if (_contesto || kIsWeb || !Platform.isIOS) return;
    _contesto = true;
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(respectSilence: true).build());
    } catch (_) { /* Le impostazioni audio di sistema non sono disponibili ovunque. */ }
  }

  /// Quando arriva un manifesto nuovo: scarica i brani che mancano e, se serve, passa da una musica all'altra.
  static void _ascoltaManifesto() {
    if (_ascolto) return;
    _ascolto = true;
    AspettoRemoto.versione.addListener(() => unawaited(_preparaRemota()));
  }

  static Future<void> _preparaRemota() async {
    if (!musica || _prova) return;
    await MusicaRemota.prepara();
    if (!musica || !_musicaAccesa) return;
    final vuole = !_remotoFallito && await MusicaRemota.haPronti();
    if (vuole != _modoRemoto) {
      await fermaMusica(sfuma: true);
      await avviaMusica();
    }
  }

  static AudioPlayer _piatto(int i) {
    final p = _piatti[i];
    if (p != null) return p;
    final nuovo = _piatti[i] = AudioPlayer();
    nuovo.onPlayerComplete.listen((_) {
      // ripiego: se il brano finisce senza dissolvenza (es. durata non letta) parte il prossimo
      if (_modoRemoto && _musicaAccesa && i == _corrente && !_incrocio) unawaited(_passa(_giro));
    });
    return nuovo;
  }

  static Future<bool> _avviaRemota() async {
    try {
      await Future.wait([_piatto(0).setReleaseMode(ReleaseMode.stop), _piatto(1).setReleaseMode(ReleaseMode.stop)]);
      _modoRemoto = true;
      _musicaAccesa = true;
      _mix = _obiettivo;
      final giro = ++_giro;
      if (!await _suonaProssimo(giro, const Duration(milliseconds: 2500))) {
        _modoRemoto = false;
        _musicaAccesa = false;
        return false;
      }
      _orologio?.cancel();
      // ogni 2 secondi (prima ogni mezzo secondo, 13/12/2026: meno chiamate al lettore audio = telefono più fresco)
      _orologio = Timer.periodic(_passoControllo, (_) => unawaited(_controlla(giro)));
      return true;
    } catch (_) {
      _modoRemoto = false;
      _musicaAccesa = false;
      return false;
    }
  }

  /// Il prossimo brano: ordine mescolato, mai lo stesso due volte di fila (se ce n'è più di uno).
  static BranoRemoto? _scegli(List<BranoRemoto> elenco) {
    if (elenco.isEmpty) return null;
    final ids = {for (final b in elenco) b.id};
    _coda.removeWhere((id) => !ids.contains(id));
    if (_coda.isEmpty) {
      _coda.addAll(ids.toList()..shuffle(_casuale));
      if (_coda.length > 1 && _coda.first == _ultimo) _coda.add(_coda.removeAt(0));
    }
    final id = _coda.removeAt(0);
    _ultimo = id;
    return elenco.firstWhere((b) => b.id == id);
  }

  /// Fa partire il prossimo brano sul piatto libero e lo porta su mentre l'altro scende.
  static Future<bool> _suonaProssimo(int giro, Duration durata) async {
    final elenco = MusicaRemota.brani();
    for (var tentativo = 0; tentativo < elenco.length; tentativo++) {
      final b = _scegli(elenco);
      if (b == null) return false;
      final sorgente = await MusicaRemota.sorgente(b, scarica: false);
      if (sorgente == null) continue;
      if (giro != _giro || !_musicaAccesa) return false;
      final nuovo = 1 - _corrente, vecchio = _corrente;
      final p = _piatto(nuovo);
      try {
        _livelli[nuovo] = 0;
        await p.setVolume(0);
        await p.setSource(sorgente);
        if (giro != _giro || !_musicaAccesa) return false;
        if (_visibile && musica) await p.resume();
      } catch (_) {
        continue;
      }
      _corrente = nuovo;
      await _dissolvi(giro, nuovo, vecchio, durata);
      return true;
    }
    return false;
  }

  static Future<void> _dissolvi(int giro, int entra, int esce, Duration durata) async {
    const passi = 20;
    final da = _livelli[esce];
    for (var passo = 1; passo <= passi; passo++) {
      if (giro != _giro || !_musicaAccesa) return;
      final t = passo / passi, liscio = t * t * (3 - 2 * t);
      _livelli[entra] = liscio;
      _livelli[esce] = da * (1 - liscio);
      try { await _volumi(); } catch (_) { /* Un passo di dissolvenza saltato non interrompe i successivi. */ }
      await Future<void>.delayed(durata ~/ passi);
    }
    if (giro != _giro) return;
    _livelli[esce] = 0;
    try { await _piatti[esce]?.stop(); } catch (_) { /* Il lettore uscente potrebbe essere già fermo. */ }
  }

  /// Ogni 2 secondi: quando mancano 4-6 secondi alla fine del brano parte il prossimo in dissolvenza
  /// (il margine di un passo fa sì che la dissolvenza di 4 secondi finisca prima che il brano si chiuda).
  static Future<void> _controlla(int giro) async {
    if (giro != _giro || !_modoRemoto || !_musicaAccesa || _incrocio || !_visibile) return;
    try {
      final p = _piatti[_corrente];
      if (p == null) return;
      final pos = await p.getCurrentPosition(), dur = await p.getDuration();
      if (pos == null || dur == null || dur.inMilliseconds <= 0) return;
      if (dur - pos <= _dissolvenza + _passoControllo) await _passa(giro);
    } catch (_) { /* La posizione sarà riletta al prossimo controllo. */ }
  }

  static Future<void> _passa(int giro) async {
    if (_incrocio || giro != _giro) return;
    _incrocio = true;
    try {
      // a fine Natale (o se il server cambia l'elenco) i brani nuovi entrano al cambio di brano
      if (!await _suonaProssimo(giro, _dissolvenza) && giro == _giro && _musicaAccesa) {
        final p = _piatti[_corrente];
        if (p != null) { await p.seek(Duration.zero); await p.resume(); }
      }
    } catch (_) {
    } finally {
      _incrocio = false;
    }
  }

  static void _visibilita(bool visibile) {
    _inVista = visibile;
    _applicaPausa();
  }

  static void _applicaPausa() {
    _operazioneMusica = _operazioneMusica.then((_) async {
      if (!_musicaAccesa) return;
      try {
        final players = _modoRemoto
            ? [for (var i = 0; i < 2; i++) if (_livelli[i] > 0 && _piatti[i] != null) _piatti[i]!]
            // lo strato «caldo» a volume zero resta fermo: un lettore in meno che decodifica
            : [_calma!, if (!_caldaSospesa) _calda!];
        for (final player in players) {
          if (_visibile && musica) { await player.resume(); } else { await player.pause(); }
        }
      } catch (_) { /* I lettori potrebbero essere già sospesi dal sistema. */ }
    });
  }

  /// Controlla ogni 15 s se il giocatore non tocca da troppo tempo (regola musica.pausa_riposo_secondi).
  static void _sorvegliaRiposo() {
    if (_guardiaRiposo != null) return;
    Ritmo.alTocco(() {
      if (!_riposoLungo) return;
      _riposoLungo = false;
      _applicaPausa();
    });
    _guardiaRiposo = Timer.periodic(const Duration(seconds: 15), (_) {
      final soglia = AspettoRemoto.regola<int>('musica.pausa_riposo_secondi', 180);
      if (soglia <= 0 || _riposoLungo || !_musicaAccesa) return;
      if (Ritmo.senzaTocchi.inSeconds >= soglia) {
        _riposoLungo = true;
        _applicaPausa();
      }
    });
  }

  static Future<void> fermaMusica({bool sfuma = false}) {
    ++_transizione;
    ++_giro;
    _orologio?.cancel();
    _orologio = null;
    return _operazioneMusica = _operazioneMusica.then((_) async {
      if (sfuma && _musicaAccesa) {
        // un secondo di dissolvenza prima di cambiare musica, niente stacchi
        final remoto = _modoRemoto, prima = [..._livelli], mix = _mix;
        for (var passo = 1; passo <= 10; passo++) {
          final k = 1 - passo / 10;
          try {
            if (remoto) {
              for (var i = 0; i < 2; i++) { await _piatti[i]?.setVolume(_volumeRemoto() * prima[i] * k); }
            } else {
              await _calma?.setVolume(.58 * (1 - .20 * mix) * k);
              await _calda?.setVolume(.49 * mix * k);
            }
          } catch (_) { /* La sessione audio può essere già chiusa. */ }
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
      _musicaAccesa = false;
      _modoRemoto = false;
      _livelli[0] = _livelli[1] = 0;
      try { await _calma?.stop(); await _calda?.stop(); } catch (_) { /* I lettori locali potrebbero essere già fermi. */ }
      try { for (final p in _piatti) { await p?.stop(); } } catch (_) { /* I lettori remoti potrebbero essere già fermi. */ }
    });
  }

  /// Volume dei brani del server: un po' più su quando sei vicino alla parola.
  static double _volumeRemoto() => _sbloccoInPrimoPiano ? 0 : (.55 * (1 + .15 * _mix)).clamp(0.0, 1.0);

  static Future<void> _volumi() async {
    if (_modoRemoto) {
      final v = _volumeRemoto();
      await Future.wait([
        for (var i = 0; i < 2; i++) if (_piatti[i] != null) _piatti[i]!.setVolume(v * _livelli[i]),
      ]);
      return;
    }
    await Future.wait([
      _calma!.setVolume(_sbloccoInPrimoPiano ? 0 : .58 * (1 - .20 * _mix)),
      _calda!.setVolume(_sbloccoInPrimoPiano ? 0 : .49 * _mix),
    ]);
    // lo strato caldo si ferma quando non si sente e riparte allineato a quello calmo quando serve
    if (!_musicaAccesa) return;
    if (_mix <= 0 && !_caldaSospesa) {
      _caldaSospesa = true;
      await _calda!.pause();
    } else if (_mix > 0 && _caldaSospesa) {
      _caldaSospesa = false;
      if (_visibile && musica) {
        final pos = await _calma!.getCurrentPosition();
        if (pos != null) await _calda!.seek(pos);
        await _calda!.resume();
      }
    }
  }

  static Future<void> primoPianoSblocco(bool attivo) async {
    _sbloccoInPrimoPiano = attivo;
    if (_musicaAccesa) {
      try { await _volumi(); } catch (_) { /* Il volume verrà ricalcolato al prossimo aggiornamento. */ }
    }
  }

  static Future<void> vicinanza(double pct) async {
    final caldo = ((pct - 20) / 70).clamp(0.0, 1.0);
    if (_obiettivo == caldo) return;
    _obiettivo = caldo;
    final id = ++_transizione;
    if (!_musicaAccesa) return;
    final prima = _mix;
    try {
      for (var passo = 1; passo <= 12; passo++) {
        if (id != _transizione || !_musicaAccesa || !musica) return;
        final t = passo / 12;
        _mix = prima + (caldo - prima) * t * t * (3 - 2 * t);
        await _volumi();
        if (passo < 12) await Future<void>.delayed(const Duration(milliseconds: 60));
      }
    } catch (_) { /* La musica è facoltativa e il gioco prosegue in silenzio. */ }
  }
}
