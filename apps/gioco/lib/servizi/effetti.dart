import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'aspetto_remoto.dart';
import 'musica_remota.dart';
import 'ritmo.dart';
import 'sessione_audio.dart';

/// Idea 96 e 76: suoni, vibrazioni e musica ambient, ognuno disattivabile dal profilo.
/// La musica dentro l'app ha due strati (calmo e caldo): più ti avvicini alla parola, più si sente quello caldo.
/// Se il server manda dei brani (eco/musica.js) suonano quelli, in fila con dissolvenza.
class Effetti {
  static SharedPreferences? _p;
  static bool suoni = true, vibrazioni = true, musica = true;

  // La prima apertura eredita l'eventuale silenzioso della vecchia versione.
  static bool? _voceMira;
  static bool get voceMira => _voceMira ?? suoni;
  static final sessione = SessioneAudio()..addListener(_aggiornaUscita);
  static bool _ultimaUscita = true;
  static final _parlato = DissolvenzaVoce(() {
    if (_sfumaVoce) unawaited(_regolaVolumi().catchError((Object _) {}));
  });
  static bool get _sfumaVoce => _musicaAccesa && musica && _visibile;

  static Future<void> preparaMira() async {
    if (!_prova) {
      _osservaVisibilita();
      await _contestoAudio();
    }
  }

  static void iniziaMira(Object chi) =>
      _parlato.inizia(chi, sfuma: _sfumaVoce);
  static void terminaMira(Object chi) =>
      _parlato.termina(chi, sfuma: _sfumaVoce);

  /// Nelle prove automatiche non c'è audio.
  static final bool _prova = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  // Tre tasti brevi, una voce per le risposte e due code indipendenti
  // per esito e premio. La digitazione non tronca una vittoria.
  static final _voci = List.generate(6, (_) => _Voce());
  static int _timbro = 0;
  static final _tempoTasti = Stopwatch();
  static Timer? _eco, _finale, _invio;
  static final _provaAptica = <Timer>[];
  static int _generazione = 0;
  static final _casuale = math.Random();
  static AudioPlayer? _calma, _calda;
  static Future<void> _operazioneMusica = Future.value();
  static double _mix = 0, _obiettivo = 0;
  static int _transizione = 0;
  static double _livelloPartita = 1, _livelloAtteso = 1;
  static MusicaPartita? _partita;
  // Inciso locale di dieci secondi. Nessun lettore attivo fuori dal finale,
  // nessun timer proprio. Gli effetti sonori hanno un interruttore distinto.
  static final _battito = _Voce();
  static bool _inFinale = false;
  static void _fermaBattito() {
    if (!_inFinale) return;
    _inFinale = false;
    _battito.ferma();
  }

  @visibleForTesting
  static bool get finaleRitmico => _inFinale;

  /// Un solo direttore alla volta, anche durante il cambio di round.
  static MusicaPartita iniziaPartita({double migliore = 0, int? secondi}) {
    _fermaBattito();
    final regia = _partita = MusicaPartita._(migliore, secondi);
    regia._applica();
    if (secondi != null) regia._ritmo(secondi);
    return regia;
  }

  @visibleForTesting
  static ({double caldo, double livello}) get obiettivoPartita =>
      (caldo: _obiettivo, livello: _livelloAtteso);

  static void _allineaMix() {
    _mix = _obiettivo;
    _livelloPartita = _livelloAtteso;
  }
  static bool _inVista = true, _riposoLungo = false, _caldaSospesa = false;
  static Timer? _guardiaRiposo;

  /// La musica suona: app davanti e giocatore presente. 15/12/2026 (telefono bollente): dopo
  /// `musica.pausa_riposo_secondi` (180) senza tocchi la musica si mette in pausa e riparte al primo tocco
  /// (prima i due lettori giravano anche col telefono dimenticato sul tavolo); 0 = mai.
  static bool get _visibile => sessione.disponibile && !_riposoLungo;
  static bool _musicaAccesa = false, _sbloccoInPrimoPiano = false;
  static AppLifecycleListener? _ciclo;

  /// Nessuna traccia mostra una barra di avanzamento. Il lettore predefinito
  /// chiederebbe un frame e la posizione nativa a ogni refresh dello schermo,
  /// anche a scena immobile. Restano disponibili le letture esplicite per
  /// sincronizzare gli strati e avviare le dissolvenze.
  static AudioPlayer creaLettore() => AudioPlayer()..positionUpdater = null;

  static void carica(SharedPreferences p) {
    _p = p;
    suoni = p.getBool('affinity-suoni') ?? true;
    _voceMira = p.getBool('affinity-voce-mira') ?? suoni;
    if (!_prova) _osservaVisibilita();
    vibrazioni = p.getBool('affinity-vibrazioni') ?? true;
    musica = p.getBool('affinity-musica') ?? true; // accesa di default (13/12/2026, regola di Andrei: funzioni nuove accese)
  }

  static Future<void> imposta({bool? suoni, bool? vibrazioni, bool? musica, bool? voceMira}) async {
    _voceMira = voceMira ?? Effetti.voceMira;
    if (suoni != null) {
      Effetti.suoni = suoni;
      if (!suoni) {
        _fermaEffetti();
      } else {
        unawaited(preparaTasti());
      }
    }
    if (vibrazioni == false) _annullaEco();
    if (vibrazioni != null) Effetti.vibrazioni = vibrazioni;
    if (musica != null) {
      Effetti.musica = musica;
      musica ? await avviaMusica() : await fermaMusica();
    }
    await _p?.setBool('affinity-voce-mira', Effetti.voceMira);
    await _p?.setBool('affinity-suoni', Effetti.suoni);
    await _p?.setBool('affinity-vibrazioni', Effetti.vibrazioni);
    await _p?.setBool('affinity-musica', Effetti.musica);
  }

  /// forza: 0 selezione, 1 leggera, 2 media, 3 forte.
  static void vibra([int forza = 2]) {
    if (!vibrazioni) return;
    if (!_prova) _osservaVisibilita();
    if (!_inVista) return;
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

  static void _annullaEco() {
    _invio?.cancel();
    _eco?.cancel();
    _finale?.cancel();
    for (final timer in _provaAptica) {
      timer.cancel();
    }
    _provaAptica.clear();
  }

  // Una stessa scala per timbro, ritmo aptico e strato musicale.
  static int _fascia(double percentuale) => switch (percentuale) {
    >= 95 => 5,
    >= 80 => 4,
    >= sogliaCaldo => 3,
    >= 40 => 2,
    >= 20 => 1,
    _ => 0,
  };

  /// Sei gradi nella stessa tonalità delle due basi musicali. Più la
  /// soluzione è vicina, più il secondo impulso si avvicina al primo.
  static void tentativo(double percentuale, {bool record = false}) {
    _annullaEco();
    final forza = forzaTentativo(percentuale);
    vibra(forza);
    final grado = _fascia(percentuale);
    if (_inVista && vibrazioni && forza == 2) {
      final intervallo = const [142, 108, 83][grado - 3];
      _eco = Timer(Duration(milliseconds: intervallo), () => vibra(2));
    }
    const note = ['freddo', 'freddo_2', 'freddo_3', 'vicino', 'vicino_2', 'vicino_3'];
    // La terza nota del record coincide con l’arrivo della scia a 240 ms.
    // L’accordo è già mixato nel campione, anche su telefoni lenti.
    final timbro = record ? 'scia_${grado + 1}' : note[grado];
    unawaited(_riproduci(3, timbro, .46 + .045 * grado));
  }

  /// I tre accenti cadono sul basso, sulla quinta e sulla risoluzione.
  static void vibraSoluzione() {
    _annullaEco();
    if (!vibrazioni || !_inVista) return;
    vibra(3);
    _eco = Timer(const Duration(milliseconds: 225), () => vibra(3));
    _finale = Timer(const Duration(milliseconds: 360), () => vibra(3));
  }

  /// Fa sentire in fila i tre livelli (leggera, media, soluzione) quando si
  /// accende l'interruttore nelle impostazioni.
  static void provaVibrazioni() {
    _annullaEco();
    if (!vibrazioni || !_inVista) return;
    vibra(1);
    _provaAptica.addAll([
      Timer(const Duration(milliseconds: 450), () => vibra(2)),
      Timer(const Duration(milliseconds: 570), () => vibra(2)),
      Timer(const Duration(milliseconds: 1100), vibraSoluzione),
    ]);
  }

  static const _tasti = ['tocco', 'tocco_2', 'tocco_3'];
  static const _livelliTasti = [.28, .28, .43];
  static bool _preparati = false;

  /// I tre timbri si preparano in parallelo senza aspettare la prima lettera.
  static Future<void> preparaTasti() async {
    if (_preparati || !suoni || _prova || !sessione.disponibile) return;
    _preparati = true;
    _osservaVisibilita();
    final generazione = _generazione;
    await _contestoAudio();
    if (!suoni || !sessione.disponibile || generazione != _generazione) {
      _preparati = false;
      return;
    }
    for (var i = 0; i < _tasti.length; i++) {
      unawaited(_voci[i].suona(_tasti[i], _livelliTasti[i], prepara: true));
    }
  }

  /// Non sommare i clic in caso di ripetizione automatica o multi-touch.
  static void tasto({bool invio = false, bool cancella = false, bool ripetuto = false}) {
    if (!_inVista || (!suoni && !vibrazioni)) return;
    if (!invio && _tempoTasti.isRunning && _tempoTasti.elapsedMilliseconds < 44) return;
    _tempoTasti..reset()..start();
    // L'invio ha il timbro più alto. Il cancellatore resta grave, più
    // discreto quando si tiene premuto, senza vibrare a ogni ripetizione.
    final i = invio ? 2 : cancella ? 0 : (_timbro++ % 2);
    if (invio && vibrazioni) {
      // Anche una risposta locale attende un Future. Lascia al risultato
      // due fotogrammi per sostituire il tocco, senza ritardare il suono.
      _invio?.cancel();
      _invio = Timer(const Duration(milliseconds: 36), () => vibra(1));
    } else if (!ripetuto) {
      vibra(cancella ? 1 : 0);
    }
    unawaited(_riproduci(i, _tasti[i], ripetuto ? .14 : cancella ? .34 : _livelliTasti[i]));
  }

  // Le firme discrete condividono la voce delle ricompense. Nessun timer
  // dedicato: le finestre di rispetto si controllano solo al prossimo evento.
  static final _ultimoEsito = Stopwatch(), _ultimaFirma = Stopwatch();

  static Future<void> suono(String nome) => switch (nome) {
    'party_tick' => _riproduci(3, nome, .31, scadenzaMs: 120),
    'party_round' => _esito(nome, .46),
    'party_podio' => _esito(nome, .41),
    // stacchi musicali (22/12/2026): fine duello, podio e firma sonora all'avvio
    'vittoria' || 'corona' => _esito(nome, .62),
    'sconfitta' => _esito(nome, .55),
    'firma' => _riproduci(4, nome, .5),
    'costellazione' => _riproduci(4, nome, .32, scadenzaMs: 360),
    'surrexi' => _firmaGuida(),
    'tocco' => _riproduci(2, 'tocco_3', .48),
    'risposta_guida' => _riproduci(4, nome, .29),
    'grado' || 'raro' => _esito(nome, .58),
    'moneta' => _riproduci(4, nome, .55),
    'trovata' || 'primo_colpo' => _esito(nome, .73),
    'persa' => _esito(nome, .49),
    'indizio' => _riproduci(3, nome, .43),
    'vicino' => _riproduci(3, nome, .61),
    _ => _riproduci(3, nome, .47),
  };

  static Future<void> _firmaGuida() async {
    if (!suoni || _prova || !sessione.disponibile || _sbloccoInPrimoPiano ||
        (_ultimoEsito.isRunning && _ultimoEsito.elapsedMilliseconds < 2150) ||
        (_ultimaFirma.isRunning && _ultimaFirma.elapsedMilliseconds < 2800) ||
        _voci[4].occupata) return;
    _ultimaFirma..reset()..start();
    await _riproduci(4, 'surrexi', .29, scadenzaMs: 360);
  }

  // L’esito prende il posto dell’ultimo tentativo. Il tappeto musicale
  // si abbassa per il primo accordo e risale durante la coda del riverbero.
  static double _sottofondo = 1;
  static Timer? _rientro;

  static Future<void> _esito(String nome, double livello) {
    if (nome == 'persa') _annullaEco();
    if (!suoni || _prova || !sessione.disponibile) return Future.value();
    _ultimoEsito..reset()..start();
    _voci[3].ferma();
    if (musica && _musicaAccesa && _visibile && !_sbloccoInPrimoPiano) {
      final sconfitta = nome == 'persa';
      final base = sconfitta ? .78 : .58;
      _sfondo(base);
      final passo = Duration(milliseconds: sconfitta ? 70 : 110);
      _riportaMusica(base, attesa: passo * 4, passo: passo);
    }
    return _riproduci(5, nome, livello);
  }

  // Un unico risveglio durante la tenuta dell'accordo, poi otto passi
  // morbidi. Un altro esito, la pausa o il silenzioso annullano il rientro.
  static void _riportaMusica(double base, {required Duration attesa, required Duration passo}) {
    _rientro?.cancel();
    _rientro = Timer(attesa, () {
      _rientro = Timer.periodic(passo, (timer) {
        final t = (timer.tick / 8).clamp(0.0, 1.0);
        _sfondo(base + (1 - base) * t * t * (3 - 2 * t));
        if (t == 1) timer.cancel();
      });
    });
  }

  static void _sfondo(double livello) {
    _sottofondo = livello;
    if (_musicaAccesa && musica && _visibile) {
      unawaited(_regolaVolumi().catchError((Object _) {}));
    }
  }

  static void _fermaEffetti() {
    _rientro?.cancel();
    if (_sottofondo != 1) _sfondo(1);
    ++_generazione;
    for (final voce in _voci) {
      voce.ferma();
    }
  }

  static void _osservaVisibilita() {
    if (_ciclo != null) return;
    // Si può finire il caricamento quando l'app è già coperta. Il listener
    // vedrà solo i cambi successivi, quindi va letto anche lo stato iniziale.
    final stato = WidgetsBinding.instance.lifecycleState;
    if (!kIsWeb && Platform.isIOS) sessione.osservaIOS();
    _visibilita(stato == null || stato == AppLifecycleState.resumed);
    _ciclo = AppLifecycleListener(
      onStateChange: (stato) => _visibilita(stato == AppLifecycleState.resumed),
    );
  }

  static Future<void> _riproduci(int canale, String file, double livello, {int? scadenzaMs}) async {
    if (!suoni || _prova || !sessione.disponibile) return;
    _osservaVisibilita();
    final generazione = _generazione;
    await _contestoAudio();
    if (!suoni || !sessione.disponibile || generazione != _generazione) return;
    await _voci[canale].suona(file, livello, scadenzaMs: canale < 3 ? 120 : scadenzaMs);
  }

  /// Accende la musica: i brani del server se ce ne sono già sul telefono (eco/musica.js, [MusicaRemota]),
  /// altrimenti i due strati dentro l'app. Su iPhone rispetta il tasto silenzioso.
  static Future<void> avviaMusica() {
    unawaited(preparaTasti());
    if (!musica || _prova) return Future.value();
    _ascoltaManifesto();
    return _operazioneMusica = _operazioneMusica.then((_) async {
      if (!musica || _musicaAccesa) return;
      _osservaVisibilita();
      await _contestoAudio();
      if (!_remotoFallito && await MusicaRemota.haPronti()) {
        if (await _avviaRemota()) {
          _sorvegliaRiposo();
          return;
        }
        _remotoFallito = true; // file rotto o lettore che non parte: per questa volta resta la musica dell'app
      }
      _modoRemoto = false;
      final calma = _calma ??= creaLettore(), calda = _calda ??= creaLettore();
      try {
        await Future.wait([calma.setReleaseMode(ReleaseMode.loop), calda.setReleaseMode(ReleaseMode.loop)]);
        await Future.wait([
          calma.setSource(AssetSource('suoni/musica_calma.mp3')),
          calda.setSource(AssetSource('suoni/musica_calda.mp3')),
        ]);
        if (!musica) return;
        _allineaMix();
        _sottofondo = _visibile ? .05 : 1;
        await _volumi();
        _musicaAccesa = true;
        _caldaSospesa = _mix <= 0;
        if (_visibile) await Future.wait([calma.resume(), if (!_caldaSospesa) calda.resume()]);
        if (_visibile && musica && _sottofondo == .05) {
          _riportaMusica(.05, attesa: Duration.zero, passo: const Duration(milliseconds: 85));
        }
        _sorvegliaRiposo();
        unawaited(_preparaRemota());
      } catch (_) {
        _sottofondo = 1;
        _musicaAccesa = false;
        try { await Future.wait([calma.stop(), calda.stop()]); } catch (_) { /* I lettori potrebbero essere già fermi. */ }
      }
    });
  }

  // ---- musica dal server: due «piatti» che si passano il testimone con una dissolvenza
  static final _piatti = List<AudioPlayer?>.filled(2, null);
  static final _livelli = [0.0, 0.0];
  static int _corrente = 0, _giro = 0;
  static bool _modoRemoto = false, _incrocio = false, _ascolto = false, _remotoFallito = false;
  static Future<void>? _contesto;
  static Timer? _orologio;
  static final _coda = <String>[];
  static String? _ultimo;
  static const _dissolvenza = Duration(seconds: 4);
  static const _passoControllo = Duration(seconds: 2);

  /// iPhone: la musica (e i suoni) seguono il tasto silenzioso e non fermano la musica di altre app.
  static Future<void> _contestoAudio() => _contesto ??= _configuraAudio();

  static Future<void> _configuraAudio() async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(respectSilence: true).build());
    } catch (_) { /* Le impostazioni audio di sistema non sono disponibili ovunque. */ }
  }

  /// Quando arriva un manifesto nuovo: scarica i brani che mancano e, se serve, passa da una musica all'altra.
  static void _ascoltaManifesto() {
    if (_ascolto) return;
    _ascolto = true;
    Ritmo.alTocco(() {
      if (!_riposoLungo) return;
      _riposoLungo = false;
      _applicaPausa();
    });
    AspettoRemoto.versione.addListener(() {
      _sorvegliaRiposo();
      unawaited(_preparaRemota());
    });
  }

  static bool _preparazioneRimandata = false;
  static bool _puoPreparare() {
    if (!musica || _prova) return false;
    if (!_visibile) _preparazioneRimandata = true;
    return _visibile;
  }

  static Future<void> _preparaRemota() async {
    if (!_puoPreparare()) return;
    _preparazioneRimandata = false;
    await MusicaRemota.prepara(prosegui: _puoPreparare);
    if (!_puoPreparare() || !_musicaAccesa) return;
    final vuole = !_remotoFallito && await MusicaRemota.haPronti();
    if (_puoPreparare() && vuole != _modoRemoto) {
      await fermaMusica(sfuma: true);
      await avviaMusica();
    }
  }

  static AudioPlayer _piatto(int i) {
    final p = _piatti[i];
    if (p != null) return p;
    final nuovo = _piatti[i] = creaLettore();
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
      _allineaMix();
      final giro = ++_giro;
      if (!await _suonaProssimo(giro, const Duration(milliseconds: 2500))) {
        _modoRemoto = false;
        _musicaAccesa = false;
        return false;
      }
      _programmaControllo(giro);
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

  // ---- scene: ogni modalità ha i suoi brani (eco/musica.js, campo `scene`)
  static final _scene = <(Object, String)>[];
  static Timer? _cambioScena;

  /// La scena che suona: l'ultima aperta. «solo» cede il posto a chi ha aperto la partita (duello, avventura…).
  static String? get scenaAttuale =>
      (_scene.where((s) => s.$2 != 'solo').lastOrNull ?? _scene.lastOrNull)?.$2;

  /// Una schermata apre, cambia o chiude (null) la sua scena.
  static void scena(Object chi, String? nome) {
    final prima = scenaAttuale;
    final i = _scene.indexWhere((s) => identical(s.$1, chi));
    if (nome == null) {
      if (i >= 0) _scene.removeAt(i);
    } else if (i < 0) {
      _scene.add((chi, nome));
    } else {
      _scene[i] = (chi, nome);
    }
    if (_prova || scenaAttuale == prima) return;
    // un attimo di attesa: passando da una schermata all'altra non si cambia musica due volte
    _cambioScena?.cancel();
    _cambioScena = Timer(const Duration(milliseconds: 700), () => unawaited(_applicaScena()));
  }

  static Future<void> _applicaScena() async {
    if (!_inAscolto(_giro)) return; // al prossimo avvio o cambio di brano si sceglie già dalla scena giusta
    final scena = scenaAttuale, giro = _giro;
    final elenco = MusicaRemota.perScena(scena);
    if (elenco.isEmpty || elenco.any((b) => b.id == _ultimo)) return;
    if (_incrocio) {
      _cambioScena?.cancel();
      _cambioScena = Timer(_dissolvenza, () => unawaited(_applicaScena()));
      return;
    }
    // il brano della scena non è ancora sul telefono: si scarica ora, intanto continua quello di prima
    var pronto = false;
    for (final b in elenco) {
      if (await MusicaRemota.sorgente(b, scarica: false) != null) { pronto = true; break; }
    }
    if (!pronto && await MusicaRemota.sorgente(elenco.first) == null) return;
    if (scena == scenaAttuale && _inAscolto(giro)) await _passa(giro);
  }

  /// Fa partire il prossimo brano sul piatto libero e lo porta su mentre l'altro scende.
  static Future<List<BranoRemoto>> _pronti(List<BranoRemoto> elenco) async =>
      [for (final b in elenco) if (await MusicaRemota.sorgente(b, scarica: false) != null) b];

  static Future<bool> _suonaProssimo(int giro, Duration durata) async {
    // solo i brani già sul telefono; se quelli della scena mancano ancora, quelli generali
    var elenco = await _pronti(MusicaRemota.perScena(scenaAttuale));
    if (elenco.isEmpty) elenco = await _pronti(MusicaRemota.perScena(null));
    if (elenco.isEmpty) elenco = await _pronti(MusicaRemota.brani());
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
      if (giro != _giro || !_musicaAccesa) return false;
      _corrente = nuovo;
      await _dissolvi(giro, nuovo, vecchio, durata);
      return true;
    }
    return false;
  }

  /// Basi indipendenti: a metà passaggio ciascuna porta metà potenza.
  /// Per l'ingresso dal silenzio resta la rampa morbida senza compensazione.
  @visibleForTesting
  static (double, double) livelliIncrocio(double t, double da) {
    if (t <= 0) return (0, da);
    if (t >= 1) return (1, 0);
    final u = t * t * (3 - 2 * t);
    if (da == 0) return (u, 0);
    final angolo = u * math.pi / 2;
    return (math.sin(angolo), da * math.cos(angolo));
  }

  static Future<void> _dissolvi(int giro, int entra, int esce, Duration durata) async {
    const passi = 20;
    final da = _livelli[esce];
    for (var passo = 1; passo <= passi; passo++) {
      if (giro != _giro || !_musicaAccesa) return;
      // Se il sistema ci sospende, chiudi subito la dissolvenza. La pausa
      // iniziale è in coda dietro questo Future e non deve attendere la musica.
      if (!_visibile || !musica) {
        _livelli[entra] = 1;
        break;
      }
      final (ingresso, uscita) = livelliIncrocio(passo / passi, da);
      _livelli[entra] = ingresso;
      _livelli[esce] = uscita;
      try { await _volumi(); } catch (_) { /* Un passo di dissolvenza saltato non interrompe i successivi. */ }
      await Future<void>.delayed(durata ~/ passi);
    }
    if (giro != _giro) return;
    _livelli[esce] = 0;
    try { await _piatti[esce]?.stop(); } catch (_) { /* Il lettore uscente potrebbe essere già fermo. */ }
  }

  static bool _inAscolto(int giro) =>
      giro == _giro && _modoRemoto && _musicaAccesa && musica && _visibile;

  // Una lettura dopo l'avvio e una a ridosso della dissolvenza. Se il
  // lettore non conosce ancora la durata, riprova dopo due secondi.
  static void _programmaControllo(int giro, [Duration dopo = _passoControllo]) {
    if (!_inAscolto(giro) || _incrocio) return;
    _orologio?.cancel();
    _orologio = Timer(dopo, () => unawaited(_controlla(giro)));
  }

  @visibleForTesting
  static Duration attesaCambioBrano(Duration? posizione, Duration? durata) {
    if (posizione == null || posizione < Duration.zero ||
        durata == null || durata <= Duration.zero) {
      return _passoControllo;
    }
    final resta = durata - posizione - _dissolvenza - _passoControllo;
    if (resta <= Duration.zero) return Duration.zero;
    // Evita risvegli ravvicinati se la posizione del lettore è arrotondata.
    const minimo = Duration(milliseconds: 200);
    return resta < minimo ? minimo : resta;
  }

  static Future<void> _controlla(int giro) async {
    if (!_inAscolto(giro) || _incrocio) return;
    final p = _piatti[_corrente];
    if (p == null) return;
    try {
      final pos = await p.getCurrentPosition(), dur = await p.getDuration();
      if (!_inAscolto(giro) || _incrocio || p != _piatti[_corrente]) return;
      final attesa = attesaCambioBrano(pos, dur);
      if (attesa == Duration.zero) {
        await _passa(giro);
      } else {
        _programmaControllo(giro, attesa);
      }
    } catch (_) {
      _programmaControllo(giro);
    }
  }

  static Future<void> _passa(int giro) async {
    if (_incrocio || !_inAscolto(giro)) return;
    _orologio?.cancel();
    _incrocio = true;
    try {
      // a fine Natale (o se il server cambia l'elenco) i brani nuovi entrano al cambio di brano
      if (!await _suonaProssimo(giro, _dissolvenza) && _inAscolto(giro)) {
        final p = _piatti[_corrente];
        if (p != null) {
          await p.seek(Duration.zero);
          if (_inAscolto(giro)) await p.resume();
        }
      }
    } catch (_) {
    } finally {
      _incrocio = false;
      _programmaControllo(_giro);
    }
  }

  static void _visibilita(bool visibile) {
    if (_inVista == visibile) return;
    _inVista = visibile;
    if (!visibile) _annullaEco();
    sessione.primoPiano(visibile);
  }

  static void _aggiornaUscita() {
    final disponibile = sessione.disponibile;
    if (_ultimaUscita == disponibile) return;
    _ultimaUscita = disponibile;
    if (!disponibile) {
      _parlato.annulla();
      ++_transizione;
      _annullaEco();
      _fermaEffetti();
    }
    _applicaPausa();
  }

  static void _applicaPausa() {
    _orologio?.cancel();
    _guardiaRiposo?.cancel();
    if (!_visibile) {
      _fermaBattito();
      _rientro?.cancel();
      _sottofondo = 1;
    } else if (_preparazioneRimandata) {
      unawaited(_preparaRemota());
    }
    _operazioneMusica = _operazioneMusica.then((_) async {
      if (!_musicaAccesa) return;
      final riprendi = _visibile && musica;
      if (riprendi) {
        _allineaMix();
        try { await _volumi(); } catch (_) { /* Si riprova al prossimo cambio. */ }
      }
      final players = _modoRemoto
          ? [
              for (var i = 0; i < 2; i++)
                if (_piatti[i] != null && (_livelli[i] > 0 || !riprendi))
                  _piatti[i]!,
            ]
          // Lo strato caldo a volume zero resta fermo.
          : [_calma!, if (!_caldaSospesa) _calda!];
      for (final player in players) {
        // Un secondo cambio di visibilità è già in coda.
        if (riprendi != (_visibile && musica)) break;
        try {
          if (riprendi) {
            if (player.state != PlayerState.playing) await player.resume();
          } else {
            await player.pause();
          }
        } catch (_) { /* Un piatto vuoto non deve impedire la pausa dell'altro. */ }
      }
      _sorvegliaRiposo();
      _programmaControllo(_giro);
    });
  }

  // L'unico risveglio coincide con il riposo previsto. Se nel frattempo
  // qualcuno ha toccato lo schermo, si attende soltanto il tempo residuo.
  static void _sorvegliaRiposo() {
    _guardiaRiposo?.cancel();
    if (!_visibile || !_musicaAccesa || !musica) return;
    final soglia = AspettoRemoto.regola<int>('musica.pausa_riposo_secondi', 180);
    if (soglia <= 0) return;
    final resta = Duration(seconds: soglia) - Ritmo.senzaTocchi;
    if (resta > Duration.zero) {
      _guardiaRiposo = Timer(resta, _sorvegliaRiposo);
    } else {
      _riposoLungo = true;
      _applicaPausa();
    }
  }

  static Future<void> fermaMusica({bool sfuma = false}) {
    _fermaBattito();
    ++_transizione;
    ++_giro;
    _rientro?.cancel();
    _orologio?.cancel();
    _orologio = null;
    _guardiaRiposo?.cancel();
    return _operazioneMusica = _operazioneMusica.then((_) async {
      if (sfuma && _musicaAccesa) {
        // un secondo di dissolvenza prima di cambiare musica, niente stacchi
        final remoto = _modoRemoto, prima = [..._livelli], mix = _mix;
        for (var passo = 1; passo <= 10 && _visibile && musica; passo++) {
          final k = 1 - passo / 10;
          try {
            if (remoto) {
              for (var i = 0; i < 2; i++) { await _piatti[i]?.setVolume(_volumeRemoto() * prima[i] * k); }
            } else {
              await _calma?.setVolume(_gain * .58 * (1 - .20 * mix) * k);
              await _calda?.setVolume(_gain * .49 * mix * k);
            }
          } catch (_) { /* La sessione audio può essere già chiusa. */ }
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
      _sottofondo = 1;
      _musicaAccesa = false;
      _modoRemoto = false;
      _livelli[0] = _livelli[1] = 0;
      try { await _calma?.stop(); await _calda?.stop(); } catch (_) { /* I lettori locali potrebbero essere già fermi. */ }
      try { for (final p in _piatti) { await p?.stop(); } } catch (_) { /* I lettori remoti potrebbero essere già fermi. */ }
    });
  }

  static double get _gain => _sbloccoInPrimoPiano ? 0 : _sottofondo * _livelloPartita * _parlato.livello;

  /// Volume dei brani del server: un po' più su quando sei vicino alla parola.
  static double _volumeRemoto() => _gain * (.55 * (1 + .15 * _mix)).clamp(0.0, 1.0);

  static Future<void> _regolaVolumi() async {
    if (_modoRemoto) {
      final v = _volumeRemoto();
      await Future.wait([
        for (var i = 0; i < 2; i++)
          if (_piatti[i] != null && (_livelli[i] > 0 || _piatti[i]!.state == PlayerState.playing))
            _piatti[i]!.setVolume(v * _livelli[i]),
      ]);
      return;
    }
    await Future.wait([
      _calma!.setVolume(_gain * .58 * (1 - .20 * _mix)),
      if (!_musicaAccesa || !_caldaSospesa || _mix > 0)
        _calda!.setVolume(_gain * .49 * _mix),
    ]);
  }

  static Future<void> _volumi() async {
    await _regolaVolumi();
    if (_modoRemoto) return;
    // lo strato caldo si ferma quando non si sente e riparte allineato a quello calmo quando serve
    if (!_musicaAccesa) return;
    if (_mix <= 0 && !_caldaSospesa) {
      _caldaSospesa = true;
      await _calda!.pause();
    } else if (_mix > 0 && _caldaSospesa) {
      if (!_visibile || !musica) return;
      final pos = await _calma!.getCurrentPosition();
      if (pos != null) await _calda!.seek(pos);
      if (!_visibile || !musica || !_musicaAccesa || _mix <= 0) return;
      _caldaSospesa = false;
      await _calda!.resume();
    }
  }

  static Future<void> primoPianoSblocco(bool attivo) async {
    _sbloccoInPrimoPiano = attivo;
    if (attivo) _fermaBattito();
    if (_musicaAccesa) {
      try { await _volumi(); } catch (_) { /* Il volume verrà ricalcolato al prossimo aggiornamento. */ }
    }
  }

  static double _calore(double pct) =>
      pct >= 100 ? 0.0 : const [0.0, .12, .29, .53, .78, 1.0][_fascia(pct)];

  static Future<void> vicinanza(double pct) => _miscela(_calore(pct), 1);

  // Un’unica rampa per i due strati locali o il volume del brano remoto.
  // Il rientro dell'accordo di vittoria rimane indipendente e moltiplicativo.
  static Future<void> _miscela(double caldo, double livello, {bool vittoria = false}) async {
    if (_obiettivo == caldo && _livelloAtteso == livello) return;
    _obiettivo = caldo;
    _livelloAtteso = livello;
    final id = ++_transizione;
    if (!_musicaAccesa || !_visibile || !musica) return;
    final prima = _mix, base = _livelloPartita;
    // Otto intervalli da 45 ms per chiudere sull’ultimo accento aptico.
    final passi = vittoria ? 9 : caldo > prima ? (caldo >= .78 ? 6 : 8) : 14;
    try {
      for (var passo = 1; passo <= passi; passo++) {
        if (id != _transizione || !_musicaAccesa || !_visibile || !musica) return;
        final t = passo / passi;
        final k = t * t * (3 - 2 * t);
        _mix = passo == passi ? caldo : prima + (caldo - prima) * k;
        _livelloPartita = passo == passi ? livello : base + (livello - base) * k;
        await _volumi();
        if (passo < passi) await Future<void>.delayed(const Duration(milliseconds: 45));
      }
    } catch (_) { /* La musica è facoltativa e il gioco prosegue in silenzio. */ }
  }
}


/// Regia guidata dagli eventi della partita. Non misura il tempo e non apre
/// lettori. Usa il conto alla rovescia esistente, anche quando salta un secondo.
class MusicaPartita {
  double _migliore, _urgenza;
  int _senzaRecord = 0;
  bool _lettura = false;
  int _ritardi = 0;

  MusicaPartita._(this._migliore, int? secondi)
      : _urgenza = _soglia(secondi);

  static double _soglia(int? n) => switch (n ?? 0) {
    > 0 && <= 5 => 1,
    > 5 && <= 12 => .68,
    > 12 && <= 20 => .35,
    _ => 0,
  };

  void _ritmo(int secondi) {
    if (!identical(Effetti._partita, this)) return;
    if (secondi <= 0 || secondi > 10 || !Effetti.musica ||
        !Effetti._visibile || Effetti._sbloccoInPrimoPiano ||
        !AspettoRemoto.funzione('musica_dinamica') ||
        (_lettura && secondi > 5)) {
      Effetti._fermaBattito();
      return;
    }
    if (Effetti._inFinale || _ritardi >= 2 || secondi < 2 ||
        (!Effetti._musicaAccesa && !Effetti._prova)) return;
    Effetti._inFinale = true;
    if (!Effetti._prova) {
      unawaited(Effetti._battito.suona('percussioni', .21,
        scadenzaMs: 400, da: Duration(seconds: 10 - secondi),
        seSaltata: () {
          // Un solo recupero al tick successivo, senza riavviare round vecchi.
          if (identical(Effetti._partita, this)) {
            _ritardi++;
            Effetti._inFinale = false;
          }
        }));
    }
  }

  void tempo(int secondi) {
    _ritmo(secondi);
    final nuova = _soglia(secondi);
    if (nuova == _urgenza || secondi <= 0) return;
    _urgenza = nuova;
    _lettura = false;
    _applica();
  }

  void indizio() {
    _lettura = true;
    _applica();
  }

  void tentativo(double migliore) {
    _senzaRecord = migliore > _migliore ? 0 : _senzaRecord + 1;
    _migliore = migliore;
    _lettura = false;
    _applica();
  }

  void _applica() {
    if (!identical(Effetti._partita, this)) return;
    if (!AspettoRemoto.funzione('musica_dinamica')) {
      unawaited(Effetti.vicinanza(_migliore));
      return;
    }
    // Un indizio lascia spazio alla lettura fino alla mossa successiva.
    // Negli ultimi cinque secondi prevale il conto alla rovescia.
    if (_lettura && _urgenza < 1) {
      Effetti._fermaBattito();
      unawaited(Effetti._miscela(0, .68));
      return;
    }
    // In stallo il secondo strato si ritira, poi torna al nuovo record.
    // A intensità nulla il lettore caldo viene sospeso da _volumi.
    final slancio = _senzaRecord >= 4 ? 0.0 : _senzaRecord >= 2 ? .55 : 1.0;
    final caldo = math.max(_urgenza, Effetti._calore(_migliore) * slancio);
    unawaited(Effetti._miscela(caldo, .84 + .16 * caldo));
  }

  void concludi({bool vittoria = false}) {
    if (!identical(Effetti._partita, this)) return;
    Effetti._fermaBattito();
    Effetti._partita = null;
    unawaited(Effetti._miscela(0, 1,
        vittoria: vittoria && AspettoRemoto.funzione('musica_dinamica')));
  }
}

/// Un lettore per voce, conservato a fine riproduzione. Solo l'ultimo
/// comando può partire: un download lento non crea una coda di clic.
class _Voce {
  AudioPlayer? _player;
  String? _file;
  double? _volume;
  int _richiesta = 0;
  bool _inAvvio = false;
  bool get occupata => _inAvvio || _player?.state == PlayerState.playing;
  Future<void> _coda = Future.value();

  Future<void> suona(String file, double volume, {int? scadenzaMs, bool prepara = false, Duration? da, VoidCallback? seSaltata}) {
    final id = ++_richiesta;
    _inAvvio = true;
    final attesa = Stopwatch()..start();
    return _coda = _coda.then((_) async {
      if (id != _richiesta) return;
      try {
        final p = _player ??= Effetti.creaLettore();
        if (_file == null) await p.setReleaseMode(ReleaseMode.stop);
        if (p.state == PlayerState.playing) await p.stop();
        if (_file != file) {
          _file = null;
          await p.setSource(AssetSource('suoni/$file.mp3'));
          _file = file;
        }
        if (_volume != volume) {
          await p.setVolume(volume);
          _volume = volume;
        }
        if (da != null && id == _richiesta) await p.seek(da);
        if (prepara || id != _richiesta) return;
        if (scadenzaMs != null && attesa.elapsedMilliseconds > scadenzaMs) {
          seSaltata?.call();
          return;
        }
        await p.resume();
      } catch (_) {
        _file = null;
        _volume = null;
        if (id == _richiesta) seSaltata?.call();
      } finally {
        if (id == _richiesta) _inAvvio = false;
      }
    });
  }

  void ferma() {
    ++_richiesta;
    _inAvvio = false;
    _coda = _coda.then((_) async {
      try { await _player?.stop(); } catch (_) { /* Lettore già chiuso. */ }
    });
  }
}
