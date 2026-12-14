import 'dart:convert';
import 'package:http/http.dart' as http;
import 'lingua.dart';
import 'package:aehtra_core/aehtra_core.dart';
import 'package:flutter/foundation.dart';

/// Indirizzo del server del gioco. Sul telefono si usa il dominio principale cindrime.eu
/// (lo stesso Worker di affinity.sascau1607.workers.dev, che resta come riserva dove serve);
/// sul web la pagina parla con il server da cui è stata servita.
const kServerGioco = 'https://cindrime.eu';
const kServerRiserva = 'https://affinity.sascau1607.workers.dev';

Server serverGioco() =>
    ServerGioco(base: kIsWeb ? Uri.base.origin : kServerGioco);

class AvvisoManutenzione {
  final String testo;
  final DateTime fine;
  final Duration attesa;
  final Future<void> Function() verifica;
  AvvisoManutenzione(this.testo, this.fine, this.attesa, this.verifica);
}

final avvisoSolaLettura = ValueNotifier<String?>(null);
final manutenzione = ValueNotifier<AvvisoManutenzione?>(null);

class ServerGioco extends Server {
  ServerGioco({required super.base, super.client});

  @override
  Future<http.Response> get(String percorso,
      {Duration attesa = const Duration(seconds: 30),
      Map<String, String> intestazioni = const {}}) async {
    final r = await super.get(percorso, attesa: attesa, intestazioni: {
      'accept-language': Lingua.codice.value,
      ...intestazioni
    });
    _controlla(r);
    return r;
  }

  @override
  Future<http.Response> post(String percorso, Object dati,
      {Duration attesa = const Duration(seconds: 30),
      Map<String, String> intestazioni = const {}}) async {
    final r = await super.post(percorso, dati, attesa: attesa, intestazioni: {
      'accept-language': Lingua.codice.value,
      ...intestazioni
    });
    _controlla(r);
    return r;
  }

  void _controlla(http.Response r) {
    if (r.statusCode != 503) return;
    try {
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      if (j is! Map || j['attivo'] == false) return;
      if (j['solaLettura'] == true) {
        final messaggio = j['errore'];
        if (messaggio is String && messaggio.trim().isNotEmpty) {
          avvisoSolaLettura.value = messaggio.trim();
        }
        return;
      }
      if (j['codice'] != 'manutenzione') return;
      final testo = j['errore'];
      final fine = DateTime.tryParse(j['fine'] as String);
      if (testo is! String ||
          testo.trim().isEmpty ||
          fine == null ||
          !fine.isUtc) return;
      final secondi = int.tryParse(r.headers['retry-after'] ?? '') ??
          (fine.difference(DateTime.now()).inMilliseconds / 1000).ceil();
      if (secondi < 0) return;
      final attesa = Duration(seconds: secondi.clamp(1, 86400).toInt());
      final precedente = manutenzione.value;
      if (precedente != null &&
          precedente.fine.isAtSameMomentAs(fine) &&
          precedente.testo == testo) return;
      manutenzione.value =
          AvvisoManutenzione(testo, fine.toLocal(), attesa, () async {
        // Verifica di sola lettura. Non ripetere mai una scrittura o una transazione.
        await get('/api/eventi', attesa: const Duration(seconds: 6));
      });
    } catch (_) {
      // Una risposta non riconosciuta segue il normale percorso di errore.
    }
  }
}
