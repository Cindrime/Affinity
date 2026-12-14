import 'diagnostica.dart' show Diagnostica;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, ValueNotifier, visibleForTesting;
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regole delle pubblicità gentili (piano approvato da Andrei l'8/12/2026).
/// Le decide il pannello admin «Pubblicità» e arrivano dal server (GET /api/pubblicita) senza nuove build;
/// questi sono i valori di partenza, uguali a quelli del server (eco/pubblicita.js).
class RegolePubblicita {
  /// Interruttore generale «Guadagni» (8/12, Andrei): spento = niente pubblicità né acquisti con soldi veri,
  /// e nell'app spariscono tasti, prezzi, offerte e accenni. Spento di base, come sul server.
  final bool guadagni;
  final bool video, premioIndizio, premioScudo, premioDoppioDaily, premioRuota;
  final int videoAlGiorno, videoMonete;
  final bool interstiziali, saltaDopoVideo, senzaPubblicita;
  final String interstizialiDal, prezzoSenzaPubblicita;
  final int ogniPartite, minutiTra, giorniNuovo, maxGiorno;

  const RegolePubblicita({
    this.guadagni = false,
    this.video = true,
    this.videoAlGiorno = 6,
    this.videoMonete = 25,
    this.premioIndizio = true,
    this.premioScudo = true,
    this.premioDoppioDaily = true,
    this.premioRuota = true,
    this.interstiziali = false,
    this.interstizialiDal = '',
    this.ogniPartite = 5,
    this.minutiTra = 4,
    this.giorniNuovo = 3,
    this.maxGiorno = 6,
    this.saltaDopoVideo = true,
    this.senzaPubblicita = true,
    this.prezzoSenzaPubblicita = '2,99 €',
  });

  factory RegolePubblicita.da(Map j) {
    const d = RegolePubblicita();
    bool b(String k, bool x) => j[k] is bool ? j[k] as bool : x;
    int n(String k, int x) => j[k] is num ? (j[k] as num).toInt() : x;
    String s(String k, String x) => j[k] is String ? j[k] as String : x;
    return RegolePubblicita(
      guadagni: b('guadagni', d.guadagni),
      video: b('video', d.video),
      videoAlGiorno: n('videoAlGiorno', d.videoAlGiorno),
      videoMonete: n('videoMonete', d.videoMonete),
      premioIndizio: b('premioIndizio', d.premioIndizio),
      premioScudo: b('premioScudo', d.premioScudo),
      premioDoppioDaily: b('premioDoppioDaily', d.premioDoppioDaily),
      premioRuota: b('premioRuota', d.premioRuota),
      interstiziali: b('interstiziali', d.interstiziali),
      interstizialiDal: s('interstizialiDal', d.interstizialiDal),
      // anche se il server sbagliasse, mai più di 1 ogni 2 partite o meno di 1 minuto tra due
      ogniPartite: n('ogniPartite', d.ogniPartite).clamp(2, 30),
      minutiTra: n('minutiTra', d.minutiTra).clamp(1, 120),
      giorniNuovo: n('giorniNuovo', d.giorniNuovo).clamp(0, 30),
      maxGiorno: n('maxGiorno', d.maxGiorno).clamp(0, 20),
      saltaDopoVideo: b('saltaDopoVideo', d.saltaDopoVideo),
      senzaPubblicita: b('senzaPubblicita', d.senzaPubblicita),
      prezzoSenzaPubblicita: s('prezzoSenzaPubblicita', d.prezzoSenzaPubblicita),
    );
  }

  /// Video con premio davvero disponibili (interruttore generale e video accesi).
  bool get videoAttivi => guadagni && video;

  Map<String, dynamic> get json => {
        'guadagni': guadagni, 'video': video, 'videoAlGiorno': videoAlGiorno, 'videoMonete': videoMonete, 'premioIndizio': premioIndizio,
        'premioScudo': premioScudo, 'premioDoppioDaily': premioDoppioDaily, 'premioRuota': premioRuota,
        'interstiziali': interstiziali, 'interstizialiDal': interstizialiDal, 'ogniPartite': ogniPartite, 'minutiTra': minutiTra,
        'giorniNuovo': giorniNuovo, 'maxGiorno': maxGiorno, 'saltaDopoVideo': saltaDopoVideo,
        'senzaPubblicita': senzaPubblicita, 'prezzoSenzaPubblicita': prezzoSenzaPubblicita,
      };
}

/// Video con premio (solo quando li sceglie il giocatore) e rari interstiziali tra una partita e l'altra.
/// Niente banner. Chi compra «Togli pubblicità» (o ha Plus) non vede più interstiziali; i video con premio restano.
///
/// I codici veri delle unità AdMob arrivano dalla compilazione per lo store
/// (--dart-define=ADMOB_IOS_VIDEO / ADMOB_IOS_INTERSTIZIALE / ADMOB_ANDROID_…, dai segreti GitHub).
/// Senza, si usano i codici di PROVA ufficiali di Google: annunci di esempio, nessun guadagno.
class Pubblicita {
  static const _unitaIos = String.fromEnvironment('ADMOB_IOS_VIDEO', defaultValue: 'ca-app-pub-3940256099942544/1712485313');
  static const _unitaAndroid = String.fromEnvironment('ADMOB_ANDROID_VIDEO', defaultValue: 'ca-app-pub-3940256099942544/5224354917');
  static const _interIos = String.fromEnvironment('ADMOB_IOS_INTERSTIZIALE', defaultValue: 'ca-app-pub-3940256099942544/4411468910');
  static const _interAndroid = String.fromEnvironment('ADMOB_ANDROID_INTERSTIZIALE', defaultValue: 'ca-app-pub-3940256099942544/1033173712');
  static bool get codiciDiProva => (Platform.isIOS ? _unitaIos : _unitaAndroid).startsWith('ca-app-pub-3940256099942544/');

  static const _kRegole = 'pub-regole';
  static const _kPrimo = 'pub-primo-avvio';
  static const _kPartite = 'pub-partite';
  static const _kUltimo = 'pub-ultimo';
  static const _kGiorno = 'pub-giorno';
  static const _kOggi = 'pub-oggi';
  static const _kDopoVideo = 'pub-video-dopo';
  static const _kSenza = 'pub-senza';

  final SharedPreferences? _prefs;
  final Future<Map?> Function()? _leggiRegole;

  /// Vero sul telefono; nelle prove automatiche si simulano gli annunci.
  final bool reale = !kIsWeb && (Platform.isIOS || Platform.isAndroid) && !Platform.environment.containsKey('FLUTTER_TEST');
  bool _avviata = false, _puoChiedere = false;
  RewardedAd? _pronto;
  InterstitialAd? _interPronto;

  /// Regole attuali (dal server, salvate sul telefono per il prossimo avvio).
  final regole = ValueNotifier<RegolePubblicita>(const RegolePubblicita());

  /// «Togli pubblicità» comprato su questo telefono o sull'account.
  final senzaPubblicita = ValueNotifier<bool>(false);

  /// Allusive Plus attivo: niente interstiziali (lo imposta il negozio).
  bool plusAttivo = false;

  /// Ultima scelta dopo una partita (per le prove): null = interstiziale mostrato, altrimenti il motivo.
  @visibleForTesting
  String? ultimoMotivo;

  /// Copia dell'interruttore «Guadagni» per le schermate che non hanno il Gioco a portata di mano.
  static bool guadagniAccesi = false;

  Pubblicita([this._prefs, this._leggiRegole]) {
    regole.addListener(() {
      guadagniAccesi = regole.value.guadagni;
      // acceso dall'admin mentre l'app è aperta: si preparano consenso e annunci solo adesso
      if (regole.value.guadagni && _attesaAccensione) avvia();
    });
    final p = _prefs;
    if (p == null) return;
    try {
      final r = p.getString(_kRegole);
      if (r != null) regole.value = RegolePubblicita.da(jsonDecode(r) as Map);
      guadagniAccesi = regole.value.guadagni;
    } catch (_) { /* Senza regole locali valide restano i valori predefiniti. */ }
    senzaPubblicita.value = p.getBool(_kSenza) ?? false;
    if (p.getInt(_kPrimo) == null) p.setInt(_kPrimo, DateTime.now().millisecondsSinceEpoch);
  }

  /// Rilegge le regole dal server (all'avvio): vale subito, senza aggiornare l'app.
  Future<void> aggiornaRegole() async {
    try {
      final j = await _leggiRegole?.call();
      if (j == null) return;
      regole.value = RegolePubblicita.da(j);
      await _prefs?.setString(_kRegole, jsonEncode(regole.value.json));
    } catch (_) { /* La rete può mancare, restano valide le regole in memoria. */ }
  }

  Future<void> segnaSenzaPubblicita(bool si) async {
    if (si == senzaPubblicita.value) return;
    senzaPubblicita.value = si;
    await _prefs?.setBool(_kSenza, si);
  }

  bool _attesaAccensione = false;

  Future<void> avvia() async {
    if (!_attesaAccensione) {
      // prima le regole: con «Guadagni» spento niente consenso, niente ATT, nessun annuncio caricato
      _attesaAccensione = true;
      await aggiornaRegole().timeout(const Duration(seconds: 8), onTimeout: () {});
    }
    if (!regole.value.guadagni) return;
    if (!reale || _avviata) return;
    _avviata = true;
    try {
      // Consenso GDPR (Google UMP): al primo avvio, se serve, Google mostra il suo modulo;
      // gli annunci partono solo quando si possono chiedere.
      await _consenso();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      _puoChiedere = true;
      _carica();
    } catch (_) { Diagnostica.recuperoLocale('Inizializzazione video non riuscita'); }
  }

  Future<void> _consenso() {
    final fatto = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) {
        if (!fatto.isCompleted) fatto.complete();
      }),
      (_) {
        if (!fatto.isCompleted) fatto.complete();
      },
    );
    return fatto.future.timeout(const Duration(seconds: 20), onTimeout: () {});
  }

  /// Le scelte sulla pubblicità si possono cambiare da Impostazioni (quando il modulo è previsto nel paese).
  Future<bool> puoiCambiareConsenso() async {
    if (!reale || !regole.value.guadagni) return false;
    try {
      return await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  Future<void> cambiaConsenso() async {
    if (!reale) return;
    final fatto = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((_) {
      if (!fatto.isCompleted) fatto.complete();
    });
    await fatto.future;
    if (await ConsentInformation.instance.canRequestAds() && _pronto == null) {
      try {
        await MobileAds.instance.initialize();
        _puoChiedere = true;
        _carica();
      } catch (_) { /* Il caricamento successivo potrà riprovare. */ }
    }
  }

  void _carica() {
    RewardedAd.load(
      adUnitId: Platform.isIOS ? _unitaIos : _unitaAndroid,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _pronto = ad,
        onAdFailedToLoad: (_) => _pronto = null,
      ),
    );
  }

  /// iPhone: la richiesta di Apple sul tracciamento (ATT) si fa una volta, solo quando il giocatore
  /// sceglie di guardare il primo video (non all'avvio). Se dice no, gli annunci restano non personalizzati.
  /// La scritta ATT (NSUserTrackingUsageDescription) entra nell'Info.plist solo nelle build
  /// fatte con il tracciamento acceso (pubblica-store, «tracciamento»). Senza la scritta iOS
  /// chiude l'app se si chiede il permesso: quindi lo si chiede solo in quelle build.
  static const _attNellaBuild = bool.fromEnvironment('ATT_ATTIVO');

  Future<void> _chiediTracciamento() async {
    if (!Platform.isIOS || !_attNellaBuild) return;
    try {
      if (await AppTrackingTransparency.trackingAuthorizationStatus == TrackingStatus.notDetermined) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (_) { /* La richiesta facoltativa non modifica lo stato in caso di errore. */ }
  }

  /// Mostra un video. Restituisce true se il giocatore l'ha guardato fino al premio.
  Future<bool> guarda() async {
    if (kIsWeb || !regole.value.videoAttivi) return false;
    if (!reale) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await _videoVisto();
      return true;
    }
    await _chiediTracciamento();
    await avvia();
    // aspetta un po' se il video non è ancora pronto
    for (var i = 0; i < 16 && _pronto == null; i++) {
      if (i == 0) _carica();
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    final ad = _pronto;
    if (ad == null) return false;
    _pronto = null;
    final esito = Completer<bool>();
    var premio = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _carica();
        if (!esito.isCompleted) esito.complete(premio);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _carica();
        if (!esito.isCompleted) esito.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, __) => premio = true);
    final visto = await esito.future;
    if (visto) await _videoVisto();
    return visto;
  }

  /// Dopo un video con premio il prossimo interstiziale salta (regola «saltaDopoVideo»).
  Future<void> _videoVisto() async => _prefs?.setBool(_kDopoVideo, true);

  // ---------------- interstiziali ----------------

  static String _giorno(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Perché ora NON si mostra un interstiziale (null = si può). Regole pure, provate in test/pubblicita_test.dart.
  static String? motivoNo(RegolePubblicita r, {
    required DateTime ora,
    required DateTime primoAvvio,
    required int partiteDaUltimo,
    required DateTime? ultimo,
    required int oggi,
    required bool dopoVideo,
    required bool senzaPubblicita,
    required bool plus,
  }) {
    if (!r.guadagni) return 'guadagni spenti';
    if (!r.interstiziali) return 'spenti';
    if (senzaPubblicita) return 'togli pubblicità';
    if (plus) return 'plus';
    if (r.interstizialiDal.isEmpty || _giorno(ora).compareTo(r.interstizialiDal) < 0) return 'non ancora';
    if (ora.difference(primoAvvio) < Duration(days: r.giorniNuovo)) return 'giocatore nuovo';
    if (partiteDaUltimo < r.ogniPartite) return 'poche partite';
    if (ultimo != null && ora.difference(ultimo) < Duration(minutes: r.minutiTra)) return 'troppo presto';
    if (oggi >= r.maxGiorno) return 'tetto del giorno';
    if (r.saltaDopoVideo && dopoVideo) return 'appena visto un video';
    return null;
  }

  /// Da chiamare a partita chiusa (riepilogo già lasciato), mai nel Daily, nella Classificata o in un duello.
  /// Conta la partita e, se le regole lo permettono, mostra un interstiziale.
  Future<void> dopoPartita() async {
    final p = _prefs;
    if (p == null || kIsWeb) return;
    final ora = DateTime.now();
    final partite = (p.getInt(_kPartite) ?? 0) + 1;
    await p.setInt(_kPartite, partite);
    final oggi = p.getString(_kGiorno) == _giorno(ora) ? (p.getInt(_kOggi) ?? 0) : 0;
    final ultimoMs = p.getInt(_kUltimo);
    final motivo = motivoNo(regole.value,
        ora: ora,
        primoAvvio: DateTime.fromMillisecondsSinceEpoch(p.getInt(_kPrimo) ?? ora.millisecondsSinceEpoch),
        partiteDaUltimo: partite,
        ultimo: ultimoMs == null ? null : DateTime.fromMillisecondsSinceEpoch(ultimoMs),
        oggi: oggi,
        dopoVideo: p.getBool(_kDopoVideo) ?? false,
        senzaPubblicita: senzaPubblicita.value,
        plus: plusAttivo);
    ultimoMotivo = motivo;
    if (motivo == 'appena visto un video') {
      // questo interstiziale salta: si ricomincia a contare le partite
      await p.setInt(_kPartite, 0);
      await p.setBool(_kDopoVideo, false);
      return;
    }
    if (motivo != null) {
      // tra poco potrebbe toccare: si prepara l'annuncio in anticipo, così non si aspetta
      if (motivo == 'poche partite' && partite >= regole.value.ogniPartite - 1) _caricaInterstiziale();
      return;
    }
    final mostrato = await _mostraInterstiziale();
    if (!mostrato) return;
    await p.setInt(_kPartite, 0);
    await p.setBool(_kDopoVideo, false);
    await p.setInt(_kUltimo, DateTime.now().millisecondsSinceEpoch);
    await p.setString(_kGiorno, _giorno(ora));
    await p.setInt(_kOggi, oggi + 1);
  }

  void _caricaInterstiziale() {
    if (!reale || !_puoChiedere || _interPronto != null) return;
    InterstitialAd.load(
      adUnitId: Platform.isIOS ? _interIos : _interAndroid,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interPronto = ad,
        onAdFailedToLoad: (_) => _interPronto = null,
      ),
    );
  }

  /// Mai aspettare il giocatore: se l'annuncio non è già pronto, si salta (e si prepara per la prossima volta).
  Future<bool> _mostraInterstiziale() async {
    if (!reale) return true; // nelle prove si conta come mostrato
    final ad = _interPronto;
    if (ad == null) {
      _caricaInterstiziale();
      return false;
    }
    _interPronto = null;
    final fine = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!fine.isCompleted) fine.complete(true);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!fine.isCompleted) fine.complete(false);
      },
    );
    try {
      await ad.show();
    } catch (_) {
      if (!fine.isCompleted) fine.complete(false);
    }
    return fine.future.timeout(const Duration(minutes: 3), onTimeout: () => false);
  }
}
