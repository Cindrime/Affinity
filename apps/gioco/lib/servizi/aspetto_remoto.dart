import 'diagnostica.dart' show Diagnostica;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:aehtra_core/aehtra_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding, WidgetsBindingObserver, AppLifecycleState;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'tema_festa.dart';
import 'indirizzo_server.dart';

/// «Modifica aspetto» (6/12/2026): immagini e scritte del gioco cambiate dal pannello admin,
/// senza una nuova build. Il server (GET /api/aspetto) dice quali immagini e scritte sono state
/// sostituite; le immagini si scaricano una volta e restano sul telefono.
///
/// Le immagini passano da [BundleAspetto]: tutto il gioco usa `Image.asset` / `AssetImage`, che
/// leggono dal bundle; se per quel percorso c'è una versione approvata si usa quella, altrimenti
/// l'originale dentro l'app. Senza rete, o se qualcosa va storto, resta tutto com'era.
/// Le voci con «dal»/«al» valgono solo in quel periodo (servirà ai temi delle feste).
class AspettoRemoto {
  static const _nomeManifesto = 'manifesto.json';
  static final versione = ValueNotifier<int>(0);
  static final Map<String, Uint8List> _immagini = {};
  static Map<String, dynamic> _manifesto = const {};
  static Directory? _cartella;
  static Server? _server;
  static bool get _prova => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  /// Immagine approvata per quel percorso (null = si usa l'originale). Per i personaggi vince
  /// la skin scelta dal giocatore, poi quella dell'evento in corso, poi «Modifica aspetto».
  static Uint8List? immagine(String percorso) {
    if (percorso.startsWith(_cartellaPersonaggi)) {
      final skin = _skinPer(percorso);
      if (skin != null) return skin;
    }
    return _immagini[percorso];
  }

  // ---- Catalogo Studio (6/12/2026): premi, skin e bundle creati dal pannello admin.
  static const _cartellaPersonaggi = 'assets/grafica/personaggi/';

  /// Percorso «finto» con cui le immagini del catalogo passano dal bundle (così Image.asset funziona).
  static String percorsoCatalogo(String id, [String? posa]) => 'assets/remoti/${posa == null ? id : '${id}_$posa'}.png';

  /// Temi delle feste pronti (in corso o in arrivo): li sceglie [TemaFesta].
  static List<Map<String, dynamic>> get temi {
    final x = _manifesto['temi'];
    if (x is! List) return const [];
    return [for (final t in x) if (t is Map) Map<String, dynamic>.from(t)];
  }

  /// Brani della musica di sottofondo dal server (eco/musica.js): li sceglie [MusicaRemota].
  static List<Map<String, dynamic>> get musica {
    final m = _manifesto['musica'];
    final x = m is Map ? m['brani'] : null;
    if (x is! List) return const [];
    return [for (final b in x) if (b is Map) Map<String, dynamic>.from(b)];
  }

  /// Premi e bundle pubblicati (id → voce del manifesto).
  static Map<String, Map<String, dynamic>> get premi => _gruppo('premi');
  static Map<String, Map<String, dynamic>> get bundle => _gruppo('bundle');
  static Map<String, Map<String, dynamic>> _gruppo(String g) {
    final x = _manifesto[g];
    if (x is! Map) return const {};
    return {for (final e in x.entries) if (e.value is Map) '${e.key}': Map<String, dynamic>.from(e.value as Map)};
  }

  /// Skin indossate dal giocatore: personaggio → id della skin (le imposta il gioco dai progressi).
  static Map<String, String> _skinScelte = const {};
  static void scegliSkin(Map<String, String> scelte) {
    if (mapEquals(scelte, _skinScelte)) return;
    _skinScelte = Map.of(scelte);
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    versione.value++;
  }

  static final _posaPersonaggio = RegExp(r'^assets/grafica/personaggi/([a-z]+)_([a-z0-9]+)\.png$');
  static Uint8List? _skinPer(String percorso) {
    final m = _posaPersonaggio.firstMatch(percorso);
    if (m == null) return null;
    final personaggio = m.group(1)!, posa = m.group(2)!;
    Uint8List? da(String id) {
      final pose = premi[id]?['pose'];
      if (pose is! Map || pose.isEmpty) return null;
      // se manca quella posa si usa la principale, così il personaggio resta coerente
      return _immagini[percorsoCatalogo(id, pose.containsKey(posa) ? posa : 'base')];
    }
    final scelta = _skinScelte[personaggio];
    if (scelta != null && scelta != 'originale') {
      final b = da(scelta);
      if (b != null) return b;
    }
    if (scelta == 'originale') return null;
    // skin dell'evento in corso: la vedono tutti (chi ha scelto «originale» no)
    final ora = DateTime.now();
    for (final e in premi.entries) {
      final v = e.value;
      if (v['tipo'] != 'skin' || v['evento'] != true || v['personaggio'] != personaggio || v['stato'] != 'pubblicato') continue;
      final dal = DateTime.tryParse('${v['dal'] ?? ''}'), al = DateTime.tryParse('${v['al'] ?? ''}');
      if (dal == null || al == null || ora.isBefore(dal) || !ora.isBefore(al)) continue;
      final b = da(e.key);
      if (b != null) return b;
    }
    return null;
  }

  /// Le immagini del catalogo da scaricare: percorso finto → impronta.
  static Map<String, String> _immaginiCatalogo(Map<String, dynamic> m) {
    final out = <String, String>{};
    final premi = m['premi'], bundle = m['bundle'];
    if (premi is Map) {
      for (final e in premi.entries) {
        final v = e.value;
        if (v is! Map) continue;
        if (v['img'] is String) out[percorsoCatalogo('${e.key}')] = v['img'] as String;
        final pose = v['pose'];
        if (pose is Map) {
          for (final p in pose.entries) {
            out[percorsoCatalogo('${e.key}', '${p.key}')] = '${p.value}';
          }
        }
      }
    }
    if (bundle is Map) {
      for (final e in bundle.entries) {
        final v = e.value;
        if (v is Map && v['img'] is String) out[percorsoCatalogo('${e.key}')] = v['img'] as String;
      }
    }
    return out;
  }

  /// Voce del manifesto (chi l'ha cambiata, quando, con che richiesta) o null.
  static Map<String, dynamic>? voceImmagine(String percorso) => _attiva(_manifesto['immagini'], percorso);
  /// Regola dal server (numero, sì/no, testo o mappa), o [ripiego] se non c'è / non è del tipo giusto.
  /// Esempi: `AspettoRemoto.regola<int>('tornei.secondiEnigma', 120)`, `regola<bool>('funzioni.detective', true)`.
  /// Si cambia dal pannello admin (rotta aspetto-regola) e vale all'avvio successivo, senza build.
  static T regola<T>(String chiave, T ripiego) {
    final x = _attiva(_manifesto['regole'], chiave)?['valore'];
    if (x is T) return x;
    if (ripiego is double && x is num) return x.toDouble() as T;
    if (ripiego is int && x is num) return x.toInt() as T;
    return ripiego;
  }

  /// Interruttore: la funzione è accesa salvo che il server la spenga (`funzioni.<nome>` = false).
  static bool funzione(String nome, {bool ripiego = true}) => regola<bool>('funzioni.$nome', ripiego);

  /// Mette le voci nell'ordine deciso dal server (`ordine.<sezione>` = lista di nomi);
  /// quelle non nominate seguono nell'ordine dell'app. Senza regola l'ordine è quello dell'app.
  /// Le voci in `nascosti.<sezione>` (lista di nomi) non si mostrano.
  static List<T> ordina<T>(String sezione, Map<String, T> voci) {
    final o = regola<List>('ordine.$sezione', const []);
    final via = {for (final x in regola<List>('nascosti.$sezione', const [])) if (x is String) x};
    final nomi = [for (final x in o) if (x is String && voci.containsKey(x) && !via.contains(x)) x];
    return [
      for (final k in nomi) voci[k] as T,
      for (final e in voci.entries) if (!nomi.contains(e.key) && !via.contains(e.key)) e.value,
    ];
  }

  /// Le regole attive adesso che cominciano con [prefisso] (es. `avviso.` → tutti gli avvisi della Home),
  /// con la chiave senza prefisso e la data dell'ultima modifica.
  static Map<String, ({Object? valore, String quando})> regoleCon(String prefisso) {
    final g = _manifesto['regole'];
    if (g is! Map) return const {};
    final out = <String, ({Object? valore, String quando})>{};
    for (final k in g.keys) {
      if (k is! String || !k.startsWith(prefisso)) continue;
      final v = _attiva(g, k);
      if (v != null) out[k.substring(prefisso.length)] = (valore: v['valore'], quando: '${v['quando'] ?? ''}');
    }
    return out;
  }

  /// Frase corretta dal server per quella lingua (null = si usa il file di traduzione dell'app).
  static String? testo(String lingua, String italiano) {
    final g = _manifesto['testi'];
    if (g is! Map || g.isEmpty) return null;
    final x = _attiva(g, '$lingua|$italiano')?['valore'];
    return x is String ? x : null;
  }

  static Map<String, dynamic>? voceScritta(String chiave) => _attiva(_manifesto['scritte'], chiave);

  static Map<String, dynamic>? _attiva(Object? gruppo, String chiave) {
    if (gruppo is! Map) return null;
    final x = gruppo[chiave];
    if (x is! Map) return null;
    final ora = DateTime.now();
    final dal = DateTime.tryParse('${x['dal'] ?? ''}'), al = DateTime.tryParse('${x['al'] ?? ''}');
    if (dal != null && ora.isBefore(dal)) return null;
    if (al != null && !ora.isBefore(al)) return null;
    return Map<String, dynamic>.from(x);
  }

  /// All'avvio: prima quello che c'è già sul telefono (subito), poi il server (in sottofondo).
  static Future<void> avvia() async {
    if (_prova) return;
    try {
      _server = serverGioco();
      if (!kIsWeb) {
        _cartella = Directory('${(await getApplicationSupportDirectory()).path}/aspetto');
        final f = File('${_cartella!.path}/$_nomeManifesto');
        if (await f.exists()) await applica(jsonDecode(await f.readAsString()) as Map<String, dynamic>, salva: false);
      }
    } catch (_) { /* Senza cache resta il tema incluso. */ }
    unawaited(aggiorna());
    _ascoltaRitorno();
  }

  // ---- Modifiche visibili subito (15/12/2026): prima il manifesto si leggeva solo all'avvio a freddo,
  // così una modifica dal pannello arrivava solo a chi chiudeva e riapriva l'app. Ora si rilegge anche
  // quando l'app torna in primo piano (al massimo una volta al minuto) e ogni `aspetto.minuti` minuti
  // (10 di base) mentre è aperta. Interruttore `funzioni.aspetto_subito`.
  static DateTime _ultimaLettura = DateTime.fromMillisecondsSinceEpoch(0);
  static String? _ultimoGrezzo;
  static bool _inPrimoPiano = true, _inAscolto = false;
  static void _ascoltaRitorno() {
    if (_inAscolto) return;
    _inAscolto = true;
    try {
      WidgetsBinding.instance.addObserver(_OsservaAspetto());
    } catch (_) { /* Senza binding (prove) resta la lettura all'avvio. */ }
    Timer.periodic(const Duration(minutes: 1), (_) {
      if (!_inPrimoPiano || !funzione('aspetto_subito')) return;
      final minuti = regola<int>('aspetto.minuti', 10).clamp(2, 240);
      if (DateTime.now().difference(_ultimaLettura).inMinutes >= minuti) unawaited(aggiorna());
    });
  }

  static void _cambioStato(AppLifecycleState stato) {
    _inPrimoPiano = stato == AppLifecycleState.resumed;
    if (!_inPrimoPiano || !funzione('aspetto_subito')) return;
    if (DateTime.now().difference(_ultimaLettura).inSeconds >= 60) unawaited(aggiorna());
  }

  static Future<void> aggiorna() async {
    final s = _server;
    if (s == null) return;
    _ultimaLettura = DateTime.now();
    try {
      final r = await s.get('/api/aspetto', attesa: const Duration(seconds: 8));
      if (r.statusCode != 200) return;
      final grezzo = utf8.decode(r.bodyBytes);
      // niente di nuovo: non si tocca nulla (le immagini non si ricaricano e la Home non sfarfalla)
      if (grezzo == _ultimoGrezzo) return;
      await applica(jsonDecode(grezzo) as Map<String, dynamic>);
      _ultimoGrezzo = grezzo;
    } catch (_) { /* Offline si conserva il tema già in uso. */ }
  }

  /// Applica un manifesto: scarica le immagini che mancano, poi rende effettive le modifiche.
  static Future<void> applica(Map<String, dynamic> m, {bool salva = true}) async {
    final nuove = <String, Uint8List>{};
    final immagini = (m['immagini'] as Map?) ?? const {};
    for (final percorso in immagini.keys.cast<String>()) {
      if (_attiva(immagini, percorso) == null) continue; // fuori dal suo periodo (temi delle feste)
      final v = '${(immagini[percorso] as Map)['v'] ?? ''}';
      if (!RegExp(r'^[0-9a-f]{24}$').hasMatch(v)) continue;
      final b = await _leggiImmagine(v);
      if (b != null) nuove[percorso] = b;
    }
    // catalogo Studio e temi delle feste (questi si scaricano qualche giorno prima, così il primo giorno ci sono già)
    final catalogo = {..._immaginiCatalogo(m), ...TemaFesta.immaginiDa(m)};
    for (final e in catalogo.entries) {
      if (!RegExp(r'^[0-9a-f]{24}$').hasMatch(e.value)) continue;
      final b = await _leggiImmagine(e.value);
      if (b != null) nuove[e.key] = b;
    }
    _manifesto = m;
    _immagini
      ..clear()
      ..addAll(nuove);
    if (salva && _cartella != null) {
      try {
        await _cartella!.create(recursive: true);
        await File('${_cartella!.path}/$_nomeManifesto').writeAsString(jsonEncode(m));
        // le immagini non più usate si tolgono dal telefono
        final usate = {for (final x in immagini.values) '${(x as Map)['v']}', ...catalogo.values, ..._videoCatalogo(m), ..._immaginiRegole(m['regole'])};
        await for (final f in _cartella!.list()) {
          final nome = f.uri.pathSegments.last;
          if (nome != _nomeManifesto && !usate.contains(nome)) await f.delete();
        }
      } catch (_) { Diagnostica.recuperoLocale('Scrittura o pulizia della cache del tema non riuscita'); }
    }
    // le immagini già in memoria vanno ricaricate dal bundle
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    versione.value++;
  }

  /// Video degli sfondi animati (fase 2 dello Studio): non si scaricano all'avvio ma quando servono.
  static Iterable<String> _videoCatalogo(Map<String, dynamic> m) sync* {
    final premi = m['premi'];
    if (premi is! Map) return;
    for (final v in premi.values) {
      if (v is Map && v['video'] is String) yield v['video'] as String;
    }
  }

  /// Immagini usate dalle pagine create dal pannello (campo `img` dentro le regole).
  static Iterable<String> _immaginiRegole(Object? x) sync* {
    if (x is Map) {
      for (final e in x.entries) {
        if (e.key == 'img' && e.value is String && RegExp(r'^[0-9a-f]{24}$').hasMatch(e.value as String)) yield e.value as String;
        yield* _immaginiRegole(e.value);
      }
    } else if (x is List) {
      for (final v in x) {
        yield* _immaginiRegole(v);
      }
    }
  }

  static final Map<String, Future<File?>> _video = {};

  /// Il file del video (scaricato una volta e tenuto sul telefono), o null senza rete o sul web.
  static Future<File?> fileVideo(String impronta) {
    if (kIsWeb || _cartella == null || !RegExp(r'^[0-9a-f]{24}$').hasMatch(impronta)) return Future.value(null);
    return _video[impronta] ??= () async {
      final f = File('${_cartella!.path}/$impronta');
      try {
        if (await f.exists() && await f.length() > 0) return f;
        final b = await _leggiImmagine(impronta);
        return b == null ? null : f;
      } catch (_) {
        return null;
      } finally {
        if (!await f.exists()) _video.remove(impronta);
      }
    }();
  }

  /// Un'immagine caricata dal pannello (per le pagine create dal server), scaricata una volta e tenuta sul telefono.
  static Future<Uint8List?> immagineServer(String impronta) =>
      RegExp(r'^[0-9a-f]{24}$').hasMatch(impronta) ? _leggiImmagine(impronta) : Future.value(null);

  static Future<Uint8List?> _leggiImmagine(String v) async {
    final f = _cartella == null ? null : File('${_cartella!.path}/$v');
    try {
      if (f != null && await f.exists()) return await f.readAsBytes();
    } catch (_) { /* Una risorsa non disponibile può essere recuperata dal pacchetto. */ }
    final s = _server;
    if (s == null) return null;
    try {
      final r = await s.get('/api/aspetto/img/$v', attesa: const Duration(seconds: 20));
      if (r.statusCode != 200 || r.bodyBytes.isEmpty) return null;
      if (f != null) {
        await f.parent.create(recursive: true);
        await f.writeAsBytes(r.bodyBytes);
      }
      return r.bodyBytes;
    } catch (_) {
      return null;
    }
  }

  /// Solo per le prove.
  @visibleForTesting
  static void imposta({Map<String, Uint8List> immagini = const {}, Map<String, String> scritte = const {},
      Map<String, Map<String, dynamic>> premi = const {}, Map<String, Map<String, dynamic>> bundle = const {},
      List<Map<String, dynamic>> temi = const [], Map<String, Object> regole = const {},
      List<Map<String, dynamic>> musica = const []}) {
    _immagini
      ..clear()
      ..addAll(immagini);
    _manifesto = {
      'immagini': {for (final k in immagini.keys) if (!k.startsWith('assets/remoti/')) k: {'v': 'prova'}},
      'scritte': {for (final e in scritte.entries) e.key: {'testo': e.value}},
      'premi': premi,
      'bundle': bundle,
      'temi': temi,
      'regole': {for (final e in regole.entries) e.key: {'valore': e.value}},
      'musica': {'brani': musica},
    };
    PaintingBinding.instance.imageCache.clear();
    versione.value++;
  }
}

class _OsservaAspetto extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => AspettoRemoto._cambioStato(state);
}

/// Bundle degli asset che dà la versione approvata dall'admin quando c'è, altrimenti l'originale.
class BundleAspetto extends AssetBundle {
  final AssetBundle base;
  BundleAspetto([AssetBundle? base]) : base = base ?? rootBundle;

  @override
  Future<ByteData> load(String key) async {
    final b = AspettoRemoto.immagine(key);
    if (b == null) return base.load(key);
    return ByteData.sublistView(b);
  }

  @override
  Future<ui.ImmutableBuffer> loadBuffer(String key) async {
    final b = AspettoRemoto.immagine(key);
    if (b == null) return base.loadBuffer(key);
    return ui.ImmutableBuffer.fromUint8List(b);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) => base.loadString(key, cache: cache);

  @override
  Future<T> loadStructuredData<T>(String key, Future<T> Function(String value) parser) => base.loadStructuredData(key, parser);

  @override
  Future<T> loadStructuredBinaryData<T>(String key, FutureOr<T> Function(ByteData data) parser) =>
      base.loadStructuredBinaryData(key, parser);

  @override
  void evict(String key) => base.evict(key);

  @override
  void clear() => base.clear();
}

/// Una scritta che l'admin può cambiare: chiave stabile, dove si vede, testo originale, lunghezza massima.
class VoceScritta {
  final String chiave, dove, originale;
  final int max;
  const VoceScritta(this.chiave, this.dove, this.originale, this.max);
}

/// Scritte del gioco modificabili dal pannello admin. Per aggiungerne una: una voce qui e
/// `Scritte.t('chiave', 'Originale')` nel punto del gioco dove compare.
class Scritte {
  static const catalogo = <VoceScritta>[
    VoceScritta('home.orbe.classica', 'Home · titolo dell\'orbe grande (Classica)', 'CLASSICA', 14),
    VoceScritta('home.orbe.classica.sotto', 'Home · sotto il titolo dell\'orbe (Classica)', 'ONLINE · 1 CONTRO 1', 24),
    VoceScritta('home.orbe.classificata', 'Home · titolo dell\'orbe grande (Classificata)', 'CLASSIFICATA', 14),
    VoceScritta('home.competizioni', 'Home · pulsante rotondo a sinistra', 'Competizioni', 14),
    VoceScritta('home.competizioni.sotto', 'Home · sotto «Competizioni»', 'Tornei e leghe', 18),
    VoceScritta('home.solo', 'Home · pulsante rotondo al centro', 'Solo Mode', 14),
    VoceScritta('home.solo.sotto', 'Home · sotto «Solo Mode»', 'In singolo', 18),
    VoceScritta('home.party', 'Home · pulsante rotondo a destra', 'Party Mode', 14),
    VoceScritta('home.party.sotto', 'Home · sotto «Party Mode»', 'Con gli amici', 18),
    VoceScritta('home.bloccata', 'Home · sotto i pulsanti ancora chiusi', 'Dopo il Solo', 16),
    VoceScritta('home.storie', 'Home · pulsante in alto a sinistra', 'Storie', 12),
    VoceScritta('home.prima', 'Home · titolo per chi inizia', 'La tua prima costellazione', 32),
    VoceScritta('home.cielo', 'Home · titolo della sezione in fondo', 'Dal cielo di oggi', 28),
  ];

  /// Il testo da mostrare: quello approvato dall'admin, oppure l'originale.
  static String t(String chiave, String originale) {
    final v = AspettoRemoto.voceScritta(chiave)?['testo'];
    return v is String && v.trim().isNotEmpty ? v : originale;
  }
}
