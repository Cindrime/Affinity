import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'aspetto_remoto.dart';
import 'dati.dart';

class R8Locale {
  static const versione = 'r8-ed-0c5aabc982f7-v1';
  static const _canale = MethodChannel('allusive/r8');
  static bool get interno => const bool.fromEnvironment('ALLUSIVE_R8_INTERNO') &&
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  static bool get attivo => interno && AspettoRemoto.funzione('affinita_r8') &&
      AspettoRemoto.funzione('affinita_mira') && AspettoRemoto.funzione('affinita_stime');

  static Future<Map<String, dynamic>> _calcola(
      String lingua, String soluzione, String parola, {bool prova = false}) async {
    final r = await _canale.invokeMapMethod<String, dynamic>('score', {
      'locale': lingua == 'pt' ? 'pt-BR' : lingua,
      'solution': soluzione, 'guess': parola, 'fresh': prova,
    }).timeout(Duration(seconds: prova ? 60 : 3));
    final v = r?['cents'];
    if (r == null || r['version'] != versione || v is! int || v < 0 || v >= 10000 ||
        !((r['source'] == 'native-ed' && (!prova || r['encoded'] == 4)) ||
            (!prova && const {'cache','head-ed'}.contains(r['source'])))) {
      throw StateError('Risposta nativa non valida');
    }
    return r;
  }

  static bool _libera(Sasd motore, Enigma e, String parola) {
    final r = motore.riconosci(e, parola);
    return !r.esatta && !r.equivalenza && r.somiglia == null && r.parola == parola &&
        motore.mira?.giudicata(e.id, parola) != true &&
        motore.mira?.chiaveNuova(parola) == null;
  }

  // Opt-in separato, esclusivamente sul backend di staging autenticato.
  static Future<int?> _archivio(Gioco g, Enigma e, String l, String w, [int? cents]) async {
    if (g.cacheSoloDisponibile != versione || !g.account.registrato ||
        !AspettoRemoto.funzione('affinita_dal_server')) return null;
    final sessione = g.account.token;
    try {
      final (r, _) = await g.account.acc('r8-solo', {
        'enigma': e.id, 'versione': versione, 'parola': w,
        'locale': l == 'pt' ? 'pt-BR' : l, if (cents != null) 'centesimi': cents,
      }).timeout(const Duration(milliseconds: 500));
      final n = r?['centesimi'];
      if (sessione == g.account.token && r?['versione'] == versione &&
          const {'tabella','proposta-solo'}.contains(r?['fonte']) &&
          n is int && n >= 0 && n < 10000) return n;
    } catch (_) {
      // Offline. Al prossimo incontro si può replicare la copia SQLite.
    }
    return null;
  }

  static Future<Affinita> solo(Gioco g, Enigma e, Affinita base) async {
    final l = g.linguaMotore;
    if (!attivo || e.lingua != l || base.esatta || base.percentuale == null ||
        base.correttaDa != null || !_libera(g.sasd, e, base.parola)) return base;
    try {
      final sessione = g.account.token;
      var cents = await _archivio(g, e, l, base.parola);
      if (cents == null) {
        final r = await _calcola(l, e.parola, base.parola);
        cents = r['cents'] as int;
        if (sessione == g.account.token && attivo && _libera(g.sasd, e, base.parola)) {
          unawaited(_archivio(g, e, l, base.parola, cents).then<void>((_) {}));
        }
      }
      if (sessione != g.account.token) return base;
      if (!attivo || g.linguaMotore != l) return base;
      if (!_libera(g.sasd, e, base.parola)) return g.sasd.valuta(e, base.parola);
      return Affinita(cents / 100, base.parola);
    } catch (_) {
      return base;
    }
  }

  static Future<String> prova(Gioco g) async {
    final timer = Stopwatch()..start();
    var info = 'Build sconosciuta · atteso $versione';
    try {
      final p = await PackageInfo.fromPlatform();
      info = '${p.version} (${p.buildNumber}) · $versione · IT';
      if (!attivo) throw StateError('R8 disattivato');
      // Coppie escluse da entrambe le tabelle della revisione di prova.
      const e = Enigma(id: 'gen-0081176623181d6a7881', parola: 'candela', indizi: []);
      final m = g.sasdItaliano;
      const parole = ['pianoforte','poltrona','scacchiera','marciapiede','binario',
        'pendolo','treno','violino','formaggio','martello'];
      for (var i = 0; i < parole.length; i++) {
        final w = parole[i];
        if (!_libera(m, e, w)) continue;
        try {
          final r = await _calcola('it', e.parola, w, prova: true);
          if (!_libera(m, e, w) || r['ms'] is! int) throw StateError('Prova non valida');
          return '$info\nOK · ${r["source"]} · coppia nuova ${i+1} · ${r["cents"]/100}%'
              '\nMotore ${r["ms"]} ms · totale ${timer.elapsedMilliseconds} ms'
              '\nApp prima/dopo ${r["before"]}/${r["after"]} MiB';
        } on PlatformException catch (x) {
          if (x.code != 'seen') rethrow;
        }
      }
      throw StateError('Nessuna coppia nuova');
    } catch (x) {
      return '$info\nERRORE · nessun risultato R8 confermato · ${timer.elapsedMilliseconds} ms'
          '\n${x is PlatformException ? x.code : x}';
    }
  }
}

class ProvaR8 extends StatefulWidget {
  final Gioco gioco;
  const ProvaR8(this.gioco, {super.key});
  @override
  State<ProvaR8> createState() => _ProvaR8State();
}

class _ProvaR8State extends State<ProvaR8> {
  bool occupato = false;
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: occupato ? null : () async {
      setState(() => occupato = true);
      final testo = await R8Locale.prova(widget.gioco);
      if (!mounted) return;
      setState(() => occupato = false);
      await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('R8 sul dispositivo'),
        content: SelectableText(testo),
        actions: [
          TextButton(onPressed: () => Clipboard.setData(ClipboardData(text: testo)), child: const Text('Copia')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Chiudi')),
        ],
      ));
    },
    child: Text(occupato ? 'Calcolo sul dispositivo…' : 'Prova R8 offline · IT'),
  );
}
