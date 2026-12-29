import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'aspetto_remoto.dart';
import 'dati.dart';

/// Rilevazione in memoria della partita. Nessuna parola o identità nel rapporto.
class MisuraSoloR8 {
  final tempo = Stopwatch()..start();
  String fonte = 'base';
  String fase = '–';
  int? motoreMs, sqliteMs, reteMs, frameMs, invioMs;
  String server = 'non attivo';
  String proposta = '–';
  int codifiche = 0;
  Duration get residuo => R8Locale.limite - tempo.elapsed;
  bool get entro => residuo >= Duration.zero;
  String rapporto(bool valido) {
    final ok = valido && entro && fonte == 'native-ed' &&
        ((fase == 'cold' && codifiche == 4) || (fase == 'warm' && codifiche > 0));
    return "${ok ? 'OK' : 'NO'} · $fonte · $fase · $codifiche codifiche"
        " · ${tempo.elapsedMilliseconds}/3000 ms · primo frame ${frameMs ?? '–'} ms"
        "\nMotore ${motoreMs ?? '–'} ms · SQLite ${sqliteMs ?? '–'} ms"
        "\nServer $server ${reteMs ?? '–'} ms · proposta $proposta ${invioMs ?? '–'} ms";
  }
}

class R8Locale {
  static const limite = Duration(seconds: 3);
  static const versione = 'r9-ed-8079056ea689-hh8-v1';
  static const _canale = MethodChannel('allusive/r8');
  static bool get interno => const bool.fromEnvironment('ALLUSIVE_R8_INTERNO') &&
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  static bool get attivo => interno && AspettoRemoto.funzione('affinita_r8') &&
      AspettoRemoto.funzione('affinita_mira') && AspettoRemoto.funzione('affinita_stime');

  static Future<Map<String, dynamic>> _calcola(
      String lingua, String soluzione, String parola, {required Duration residuo, bool prova = false}) async {
    if (residuo <= Duration.zero) throw TimeoutException("Solo");
    final r = await _canale.invokeMapMethod<String, dynamic>('score', {
      'locale': lingua == 'pt' ? 'pt-BR' : lingua,
      'solution': soluzione, 'guess': parola, 'fresh': prova,
    }).timeout(residuo);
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
  static Future<(int,String)?> _archivio(Gioco g, Enigma e, String l, String w, {int? cents, MisuraSoloR8? misura}) async {
    if (g.cacheSoloDisponibile != versione || !g.account.registrato ||
        !AspettoRemoto.funzione('affinita_dal_server')) return null;
    final sessione = g.account.token;
    try {
      final (r, _) = await g.account.acc('r8-solo', {
        'enigma': e.id, 'versione': versione, 'parola': w,
        'locale': l == 'pt' ? 'pt-BR' : l, if (cents != null) 'centesimi': cents,
      }).timeout(const Duration(milliseconds: 500));
      final n = r?['centesimi'];
      if (misura != null && sessione == g.account.token && r?['versione'] == versione &&
          r?['fonte'] == 'proposta-solo' && r?.containsKey('centesimi') == true && n == null) {
        misura.server = 'assente';
      }
      if (sessione == g.account.token && r?['versione'] == versione &&
          const {'tabella','proposta-solo'}.contains(r?['fonte']) &&
          n is int && n >= 0 && n < 10000) return (n, r!['fonte'] as String);
    } catch (_) {
      // Offline. Al prossimo incontro si può replicare la copia SQLite.
    }
    return null;
  }

  static Future<Affinita> solo(Gioco g, Enigma e, Affinita base, MisuraSoloR8 misura) async {
    final l = g.linguaMotore;
    Affinita ripiego(String motivo) {
      misura.fonte = motivo;
      return base;
    }
    if (!attivo || e.lingua != l || base.esatta || base.percentuale == null ||
        base.correttaDa != null || !_libera(g.sasd, e, base.parola)) {
      return ripiego(g.sasd.mira?.giudicata(e.id, base.parola) == true ? 'tabella' : 'base');
    }
    try {
      final sessione = g.account.token;
      if (!misura.entro) return ripiego('timeout-base');
      final online = g.cacheSoloDisponibile == versione && g.account.registrato &&
          AspettoRemoto.funzione('affinita_dal_server');
      final rete = Stopwatch()..start();
      if (online) misura.server = 'non verificato';
      final hit = await _archivio(g, e, l, base.parola, misura: misura).timeout(misura.residuo);
      if (online) {
        misura.reteMs = rete.elapsedMilliseconds;
        if (hit != null) misura.server = hit.$2;
      }
      final int cents;
      if (hit == null) {
        final r = await _calcola(l, e.parola, base.parola, residuo: misura.residuo);
        cents = r['cents'] as int;
        misura.fonte = r['source'] as String;
        misura.motoreMs = r['ms'] as int?;
        misura.sqliteMs = r['sqliteMs'] as int?;
        misura.codifiche = r['encoded'] as int? ?? 0;
        misura.fase = r['phase'] as String? ?? '–';
      } else {
        cents = hit.$1;
        misura.fonte = hit.$2;
      }
      if (sessione != g.account.token || !attivo || g.linguaMotore != l) return ripiego('cambio');
      if (!_libera(g.sasd, e, base.parola)) {
        misura.fonte = 'base-aggiornata';
        return g.sasd.valuta(e, base.parola);
      }
      if (!misura.entro) return ripiego('timeout');
      if (online && hit == null) {
        final invio = Stopwatch()..start();
        misura.proposta = 'in corso';
        unawaited(_archivio(g, e, l, base.parola, cents: cents).then<void>((esito) {
          misura.invioMs = invio.elapsedMilliseconds;
          misura.proposta = esito == null ? 'non confermata' :
              esito.$1 == cents ? 'confermata' : 'diversa';
        }));
      }
      return Affinita(cents / 100, base.parola);
    } on TimeoutException {
      return ripiego('timeout');
    } on PlatformException catch (ex) {
      return ripiego('fallback-${ex.code}');
    } catch (_) {
      return ripiego('fallback');
    }
  }

  static Future<void> mostraSolo(BuildContext context, List<String> righe) async {
    final p = await PackageInfo.fromPlatform();
    if (!context.mounted) return;
    final testo = 'Solo · ${p.version} (${p.buildNumber}) · $versione\n${righe.join("\n")}';
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Ultimi tentativi Solo'),
      content: SingleChildScrollView(child: SelectableText(testo, key: const Key('r8-report'))),
      actions: [
        TextButton(onPressed: () => Clipboard.setData(ClipboardData(text: testo)), child: const Text('Copia')),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Chiudi')),
      ],
    ));
  }

  static Future<String> prova(Gioco g) async {
    final timer = Stopwatch()..start();
    var info = 'Build sconosciuta · atteso $versione';
    try {
      final p = await PackageInfo.fromPlatform();
      info = '${p.version} (${p.buildNumber}) · $versione · IT';
      if (!attivo) throw StateError('R9 disattivato');
      // Coppie escluse da entrambe le tabelle della revisione di prova.
      const e = Enigma(id: 'gen-0081176623181d6a7881', parola: 'candela', indizi: []);
      final m = g.sasdItaliano;
      const parole = ['pianoforte','poltrona','scacchiera','marciapiede','binario',
        'pendolo','treno','violino','formaggio','martello'];
      for (var i = 0; i < parole.length; i++) {
        final w = parole[i];
        if (!_libera(m, e, w)) continue;
        try {
          final r = await _calcola('it', e.parola, w, residuo: limite - timer.elapsed, prova: true);
          if (!_libera(m, e, w) || timer.elapsed > limite || r['ms'] is! int) throw StateError('Prova non valida');
          return '$info\nOK · ${r["source"]} · coppia nuova ${i+1} · ${r["cents"]/100}%'
              '\nMotore ${r["ms"]} ms · totale ${timer.elapsedMilliseconds} ms'
              '\nApp prima/dopo ${r["before"]}/${r["after"]} MiB';
        } on PlatformException catch (x) {
          if (x.code != 'seen') rethrow;
        }
      }
      throw StateError('Nessuna coppia nuova');
    } catch (x) {
      return '$info\nERRORE · nessun risultato R9 confermato · ${timer.elapsedMilliseconds} ms'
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
        title: const Text('R9 INT8 sul dispositivo'),
        content: SelectableText(testo),
        actions: [
          TextButton(onPressed: () => Clipboard.setData(ClipboardData(text: testo)), child: const Text('Copia')),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Chiudi')),
        ],
      ));
    },
    child: Text(occupato ? 'Calcolo sul dispositivo…' : 'Prova R9 INT8 offline · IT'),
  );
}
