import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'aspetto_remoto.dart';
import 'indirizzo_server.dart';

/// Un brano della musica di sottofondo che arriva dal server.
class BranoRemoto {
  final String id, titolo, url;
  final DateTime? dal, al;
  /// Dove suona (eco/musica.js): vuoto = musica generale (Home, menu).
  final List<String> scene;
  const BranoRemoto(this.id, this.titolo, this.url, this.dal, this.al, [this.scene = const []]);

  bool get generale => scene.isEmpty || scene.contains('casa');

  /// Nome del file sul telefono: cambia quando cambia la versione (`?v=`), così il file nuovo si riscarica.
  String get nomeFile {
    final v = (Uri.tryParse(url)?.queryParameters['v'] ?? '1').replaceAll(RegExp(r'[^0-9a-z]'), '');
    return '${id}_v$v.m4a';
  }
}

/// Musica di sottofondo dal server (13/12/2026, richiesta di Andrei): l'elenco dei brani arriva col
/// manifesto di «Modifica aspetto» (GET /api/aspetto → `musica`, scritto in eco/musica.js), i file si
/// scaricano una volta e restano sul telefono. Per cambiare i brani non serve una nuova build.
/// I brani di una festa (Natale) hanno `dal`/`al` e si suonano solo in quei giorni, anche senza rete.
/// L'interruttore admin «Musica dal server» (`funzioni.musica_server`) spento = musica di prima, dentro l'app.
class MusicaRemota {
  static bool get _prova => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  static Directory? _cartella;
  static final Map<String, Future<File?>> _scaricamenti = {};

  /// I brani da suonare adesso (vuoto = si usa la musica dentro l'app).
  static List<BranoRemoto> brani([DateTime? adesso]) {
    if (!AspettoRemoto.funzione('musica_server')) return const [];
    final ora = adesso ?? DateTime.now();
    final out = <BranoRemoto>[];
    for (final b in AspettoRemoto.musica) {
      final id = '${b['id'] ?? ''}', url = '${b['url'] ?? ''}';
      if (!RegExp(r'^[a-z0-9_]{1,60}$').hasMatch(id) || !url.startsWith('/')) continue;
      final dal = DateTime.tryParse('${b['dal'] ?? ''}'), al = DateTime.tryParse('${b['al'] ?? ''}');
      if (dal != null && ora.isBefore(dal)) continue;
      if (al != null && !ora.isBefore(al)) continue;
      out.add(BranoRemoto(id, '${b['titolo'] ?? id}', url, dal, al,
          [if (b['scene'] case final List scene) for (final s in scene) if (s is String) s]));
    }
    return out;
  }

  /// I brani della scena aperta. Senza scena (o se la scena non ne ha) quelli generali; in Solo si
  /// alternano i suoi e quelli generali, così la partita lunga non ripete sempre lo stesso.
  static List<BranoRemoto> perScena(String? scena, [DateTime? adesso]) {
    final tutti = brani(adesso);
    final suoi = [
      for (final b in tutti)
        if (b.scene.contains(scena) || (scena == 'solo' && b.generale)) b,
    ];
    if (suoi.isNotEmpty) return suoi;
    final generali = [for (final b in tutti) if (b.generale) b];
    return generali.isEmpty ? tutti : generali;
  }

  /// Da dove suonare il brano: il file sul telefono (scaricato ora se manca) o, sul web, l'indirizzo.
  /// null se non si riesce a scaricarlo (senza rete): quel brano si salta.
  /// Con [scarica] false dà solo i brani già sul telefono (così non si resta in silenzio ad aspettare).
  static Future<Source?> sorgente(BranoRemoto b, {bool scarica = true}) async {
    if (kIsWeb) return UrlSource(Uri.base.resolve(b.url).toString());
    if (!scarica && !await _pronto(b)) return null;
    final f = await _file(b);
    return f == null ? null : DeviceFileSource(f.path, mimeType: 'audio/mp4');
  }

  /// Scarica in sottofondo, uno alla volta, i brani che mancano e toglie dal telefono quelli finiti
  /// (es. quelli di Natale dopo il 6/1). Si chiama dopo ogni aggiornamento del manifesto.
  static Future<void> prepara({bool Function()? prosegui}) async {
    if (kIsWeb || _prova) return;
    try {
      final elenco = [
        for (final b in AspettoRemoto.musica)
          if (b['id'] is String && b['url'] is String)
            BranoRemoto('${b['id']}', '${b['titolo'] ?? ''}', '${b['url']}', null, DateTime.tryParse('${b['al'] ?? ''}')),
      ];
      final ora = DateTime.now();
      final validi = [for (final b in elenco) if (b.al == null || ora.isBefore(b.al!)) b];
      final cartella = await _dir();
      if (await cartella.exists()) {
        final tenere = {for (final b in validi) b.nomeFile};
        await for (final f in cartella.list()) {
          if (prosegui?.call() == false) return;
          final nome = f.uri.pathSegments.last;
          // Un altro aggiornamento può stare salvando lo stesso brano.
          final chiave = nome.endsWith('.part') ? nome.substring(0, nome.length - 5) : nome;
          if (f is File && !tenere.contains(nome) && !_scaricamenti.containsKey(chiave)) {
            await f.delete();
          }
        }
      }
      if (!AspettoRemoto.funzione('musica_server')) return;
      for (final b in brani()) {
        if (prosegui?.call() == false) return;
        await _file(b);
      }
    } catch (_) { /* Resta la musica inclusa quando il download non è disponibile. */ }
  }

  static Future<bool> _pronto(BranoRemoto b) async {
    try {
      final f = File('${(await _dir()).path}/${b.nomeFile}');
      return await f.exists() && await f.length() > 0;
    } catch (_) {
      return false;
    }
  }

  /// Almeno un brano di adesso è già sul telefono (sul web si suonano dall'indirizzo).
  static Future<bool> haPronti() async {
    final elenco = brani();
    if (elenco.isEmpty || _prova) return false;
    if (kIsWeb) return true;
    for (final b in elenco) {
      if (await _pronto(b)) return true;
    }
    return false;
  }

  static Future<Directory> _dir() async =>
      _cartella ??= Directory('${(await getApplicationSupportDirectory()).path}/musica');

  static Future<File?> _file(BranoRemoto b) {
    final chiave = b.nomeFile;
    return _scaricamenti[chiave] ??= () async {
      try {
        final cartella = await _dir();
        final f = File('${cartella.path}/$chiave');
        if (await f.exists() && await f.length() > 0) return f;
        final r = await http.get(Uri.parse(kServerGioco).resolve(b.url)).timeout(const Duration(seconds: 90));
        if (r.statusCode != 200 || r.bodyBytes.length < 1024) return null;
        await cartella.create(recursive: true);
        // prima in un file temporaneo: un download a metà non diventa mai un brano rotto
        final tmp = File('${f.path}.part');
        await tmp.writeAsBytes(r.bodyBytes, flush: true);
        await tmp.rename(f.path);
        return f;
      } catch (_) {
        return null;
      }
    }().whenComplete(() {
      // Una traccia scaduta può essere rimossa e ripubblicata in seguito.
      // Solo richieste ancora in corso condividono la stessa operazione.
      _scaricamenti.remove(chiave);
    });
  }
}
