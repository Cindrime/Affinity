import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'lingua.dart';

/// Surrexi per i giocatori, deciso dall'admin dal pannello (senza nuove build):
/// per la chat (con «Chiedi a Surrexi») e per «Monete e Plus» ognuno può essere
/// `spenta` («Surrexi è in viaggio»), `monete` (si paga con le monete del gioco)
/// o `soldi` (si paga con l'App Store). Il server lo dice in GET /api/surrexi-giocatori.
@immutable
class ServiziSurrexi {
  final String chat, plus;
  final bool soldiPronti;
  const ServiziSurrexi({this.chat = 'spenta', this.plus = 'spenta', this.soldiPronti = false});
  static const spenti = ServiziSurrexi();

  static String _modo(Object? v) => const ['spenta', 'monete', 'soldi'].contains(v) ? v as String : 'spenta';
  factory ServiziSurrexi.da(Map j) =>
      ServiziSurrexi(chat: _modo(j['chat']), plus: _modo(j['plus']), soldiPronti: j['soldiPronti'] == true);
  Map<String, Object> get json => {'chat': chat, 'plus': plus, 'soldiPronti': soldiPronti};

  static ServiziSurrexi? leggi(String? testo) {
    if (testo == null || testo.isEmpty) return null;
    try {
      return ServiziSurrexi.da(jsonDecode(testo) as Map);
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object o) => o is ServiziSurrexi && o.chat == chat && o.plus == plus && o.soldiPronti == soldiPronti;
  @override
  int get hashCode => Object.hash(chat, plus, soldiPronti);
}

/// Ultima scelta nota (salvata anche sul telefono, così all'avvio non si aspetta il server).
final serviziSurrexi = ValueNotifier<ServiziSurrexi>(ServiziSurrexi.spenti);

/// La chat, «Chiedi a Surrexi» in partita e il suo negozio.
bool get aethraDisponibile => serviziSurrexi.value.chat != 'spenta';

/// La parte «Plus» del reparto «Monete e Plus» del negozio.
bool get plusDisponibile => serviziSurrexi.value.plus != 'spenta';

/// Prezzo di Allusive Plus per 30 giorni pagato con le monete (eco/config.js PLUS_MONETE).
const plusMonetePrezzo = 10000;

String get messaggioViaggioAethra => tr('Dalla stella più lontana, Surrexi ha visto accendersi la tua costellazione. Sta seguendo quella luce. Continua a giocare: potresti essere tra i primi a incontrarla.');

// I servizi precedenti possono ancora firmare una battuta con il vecchio nome.
final _nomiPrecedenti = RegExp(r'\b(?:Aethra|Aehtra|Aetrha|Aertha|Aetra|Ahetra|Aeithra|Aehthra|Sureksi)\b', caseSensitive: false);
String testoDellaGuida(String testo) => testo.replaceAll(_nomiPrecedenti, tr('Surrexi'));
