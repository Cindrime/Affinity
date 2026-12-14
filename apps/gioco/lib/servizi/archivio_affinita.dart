import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:aehtra_core/aehtra_core.dart' show Server;
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// L'archivio delle percentuali (affinita.bin + motivi) aggiornato dal server, 13/12/2026.
///
/// Prima le percentuali delle soluzioni del catalogo stavano solo nella build: ogni ritocco alle
/// affinità voleva una build nuova. Ora il server dice qual è la versione in vigore
/// (GET /api/affinita/archivio, eco/archivio_affinita.js) e, se è diversa da quella in uso, l'app la
/// scarica in sottofondo (circa 40 MB, una volta per versione), controlla misura e CRC di ogni parte,
/// la salva nella cartella del gioco e la mette in uso senza fermare niente. Senza rete, o se qualcosa
/// non torna, resta l'archivio già scaricato oppure quello incluso nella build.
class ArchivioAffinita {
  ArchivioAffinita(this.cartella, this.prefs);
  final Directory cartella;
  final SharedPreferences prefs;

  static const chiaveRighe = 'affinita-righe';
  static const _chiaveTentativo = 'affinita-archivio-tentativo';

  Directory get _dir => Directory('${cartella.path}/affinita-server');
  File get _fileArchivio => File('${_dir.path}/affinita.bin');
  File get _fileMotivi => File('${_dir.path}/motivi.gz');
  File get _fileStato => File('${_dir.path}/attuale.json');

  /// Stato del salvato: versione, firma del vocabolario, versione inclusa nella build che l'ha scaricato,
  /// misure e CRC.
  Future<Map<String, dynamic>?> _stato() async {
    try {
      if (!await _fileStato.exists()) return null;
      return Map<String, dynamic>.from(jsonDecode(await _fileStato.readAsString()) as Map);
    } catch (_) {
      return null;
    }
  }

  /// All'avvio: l'archivio scaricato, se c'è, è intero (misure giuste, intestazione con la sua
  /// versione) ed è stato scaricato con questa stessa build ([inclusa] = intestazione dell'archivio
  /// della build; [parole] = righe del vocabolario). Una build nuova porta il suo archivio: quello vecchio si ignora finché il server
  /// non conferma. Il CRC completo si ricontrolla dopo, in sottofondo ([verificaSalvato]).
  Future<({Uint8List archivio, Uint8List motivi, String versione})?> salvato(Map<String, dynamic> inclusa, int parole) async {
    try {
      final s = await _stato();
      if (s == null || s['firma'] != inclusa['vocabolario'] || s['inclusa'] != inclusa['contenuto']) return null;
      final archivio = await _fileArchivio.readAsBytes();
      final motivi = await _fileMotivi.readAsBytes();
      if (archivio.length != s['byte'] || motivi.length != (s['motivi'] as Map)['byte']) return null;
      final h = Percentuali.intestazione(archivio);
      if (h['contenuto'] != s['versione'] || h['vocabolario'] != s['firma']) return null;
      // si apre davvero (righe dentro l'archivio, prime e ultime leggibili): mai un avvio che si blocca
      if (!Percentuali(archivio, parole, motivi).sano) return null;
      return (archivio: archivio, motivi: motivi, versione: s['versione'] as String);
    } catch (_) {
      return null;
    }
  }

  /// Ricontrolla il CRC dell'archivio salvato (in un isolato). False se è rovinato: allora si cancella.
  Future<bool> verificaSalvato() async {
    try {
      final s = await _stato();
      if (s == null) return false;
      final ok = await _crc(await _fileArchivio.readAsBytes()) == s['crc'] &&
          await _crc(await _fileMotivi.readAsBytes()) == (s['motivi'] as Map)['crc'];
      if (!ok) await cancella();
      return ok;
    } catch (_) {
      await cancella();
      return false;
    }
  }

  Future<void> cancella() async {
    try {
      if (await _dir.exists()) await _dir.delete(recursive: true);
    } catch (_) { /* La cache può essere già stata rimossa dal sistema. */ }
  }

  /// CRC in un isolato. Funzione sincrona a parte: la closure di Isolate.run non deve portarsi dietro
  /// un Future (vedi Gioco._sasdInIsolato).
  static Future<String> _crc(Uint8List b) => Isolate.run(() => Percentuali.crc32([b]));

  /// Il manifesto del server (null senza rete). Ricorda anche la versione delle righe singole
  /// (/api/affinita/riga) e, se è cambiata, butta quelle salvate con i pesi vecchi.
  Future<Map<String, dynamic>?> manifesto(List<Server> server) async {
    for (final s in server) {
      try {
        final r = await s.get('/api/affinita/archivio', attesa: const Duration(seconds: 10));
        if (r.statusCode != 200) continue;
        final j = Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)) as Map);
        if (j['formato'] != 1 || j['versione'] is! String || j['parti'] is! List) continue;
        final righe = j['righe'];
        if (righe is String && righe.isNotEmpty && prefs.getString(chiaveRighe) != righe) {
          await prefs.setString(chiaveRighe, righe);
          await _pulisciRighe(righe);
        }
        return j;
      } catch (_) { /* Si prova il server successivo. */ }
    }
    return null;
  }

  /// Toglie le righe singole salvate per un'altra versione (percentuali-v1-<firma>-…, percentuali-v2-<righe>-…).
  Future<void> _pulisciRighe(String righe) async {
    try {
      await for (final f in cartella.list()) {
        final nome = f.uri.pathSegments.isEmpty ? '' : f.uri.pathSegments.last;
        if (f is File && nome.startsWith('percentuali-v') && !nome.startsWith('percentuali-v2-$righe-')) await f.delete();
      }
    } catch (_) { /* La firma impedisce comunque di leggere le righe obsolete. */ }
  }

  /// Scarica la versione del [manifesto], la controlla e la salva. Torna i byte pronti da mettere in uso,
  /// oppure null (niente rete, file rovinati, già provato da poco: resta quello che c'è).
  Future<({Uint8List archivio, Uint8List motivi})?> scarica(Map<String, dynamic> manifesto, List<Server> server,
      {required String firma, required String? inclusa}) async {
    final versione = manifesto['versione'] as String;
    if (manifesto['firma'] != firma) return null;
    // una versione che non si è riusciti a scaricare si riprova dopo qualche ora, non a ogni apertura
    final ultimo = prefs.getString(_chiaveTentativo)?.split('|');
    final ora = DateTime.now().millisecondsSinceEpoch;
    if (ultimo != null && ultimo.length == 2 && ultimo[0] == versione && ora - (int.tryParse(ultimo[1]) ?? 0) < const Duration(hours: 6).inMilliseconds) {
      return null;
    }
    await prefs.setString(_chiaveTentativo, '$versione|$ora');
    try {
      Future<Uint8List?> prendi(String parte, Map atteso) async {
        for (final s in server) {
          for (var prova = 0; prova < 2; prova++) {
            try {
              final r = await s.get('/api/affinita/archivio/$versione/$parte', attesa: const Duration(seconds: 180));
              if (r.statusCode == 404) return null; // il server è già passato a un'altra versione
              if (r.statusCode != 200 || r.bodyBytes.length != atteso['byte']) continue;
              if (await _crc(r.bodyBytes) == atteso['crc']) return r.bodyBytes;
            } catch (_) { /* Il ciclo ritenta il download prima di rinunciare alla parte. */ }
          }
        }
        return null;
      }

      final parti = <Uint8List>[];
      for (var n = 0; n < (manifesto['parti'] as List).length; n++) {
        final p = await prendi('$n', (manifesto['parti'] as List)[n] as Map);
        if (p == null) return null;
        parti.add(p);
      }
      final motivi = await prendi('motivi', manifesto['motivi'] as Map);
      if (motivi == null) return null;
      final tutto = BytesBuilder(copy: false);
      for (final p in parti) {
        tutto.add(p);
      }
      final archivio = tutto.takeBytes();
      if (archivio.length != manifesto['byte']) return null;
      final h = Percentuali.intestazione(archivio);
      if (h['contenuto'] != versione || h['vocabolario'] != firma) return null;

      // si scrive prima nei .tmp e poi si rinomina: un'app chiusa a metà non lascia file mezzi
      await _dir.create(recursive: true);
      if (await _fileStato.exists()) await _fileStato.delete(); // finché non è tutto scritto non vale niente
      final tmpA = File('${_fileArchivio.path}.tmp'), tmpM = File('${_fileMotivi.path}.tmp'), tmpS = File('${_fileStato.path}.tmp');
      await tmpA.writeAsBytes(archivio, flush: true);
      await tmpM.writeAsBytes(motivi, flush: true);
      await tmpA.rename(_fileArchivio.path);
      await tmpM.rename(_fileMotivi.path);
      await tmpS.writeAsString(jsonEncode({
        'versione': versione,
        'firma': firma,
        'inclusa': inclusa,
        'byte': archivio.length,
        'crc': manifesto['crc'],
        'motivi': manifesto['motivi'],
      }), flush: true);
      await tmpS.rename(_fileStato.path);
      await prefs.remove(_chiaveTentativo);
      return (archivio: archivio, motivi: motivi);
    } catch (_) {
      return null;
    }
  }
}
