import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'lingua.dart';

/// Mira per i giocatori, deciso dall'admin dal pannello (senza nuove build):
/// per la chat (con «Chiedi a Mira») e per «Monete e Plus» ognuno può essere
/// `spenta` («Mira è in viaggio»), `monete` (si paga con le monete del gioco)
/// o `soldi` (si paga con l'App Store). Il server lo dice in GET /api/surrexi-giocatori.
@immutable
class ServiziSurrexi {
  final String chat, plus;
  final bool soldiPronti;
  /// Enigma infinito e «Fai scrivere un caso» del Detective: Mira li crea al momento, quindi si vedono solo quando Mira è accesa.
  final bool creazioni;
  const ServiziSurrexi({this.chat = 'spenta', this.plus = 'spenta', this.soldiPronti = false, this.creazioni = false});
  static const spenti = ServiziSurrexi();

  static String _modo(Object? v) => const ['spenta', 'monete', 'soldi'].contains(v) ? v as String : 'spenta';
  factory ServiziSurrexi.da(Map j) =>
      ServiziSurrexi(chat: _modo(j['chat']), plus: _modo(j['plus']), soldiPronti: j['soldiPronti'] == true, creazioni: j['creazioni'] == true);
  Map<String, Object> get json => {'chat': chat, 'plus': plus, 'soldiPronti': soldiPronti, 'creazioni': creazioni};

  static ServiziSurrexi? leggi(String? testo) {
    if (testo == null || testo.isEmpty) return null;
    try {
      return ServiziSurrexi.da(jsonDecode(testo) as Map);
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object o) => o is ServiziSurrexi && o.chat == chat && o.plus == plus && o.soldiPronti == soldiPronti && o.creazioni == creazioni;
  @override
  int get hashCode => Object.hash(chat, plus, soldiPronti, creazioni);
}

/// Ultima scelta nota (salvata anche sul telefono, così all'avvio non si aspetta il server).
final serviziSurrexi = ValueNotifier<ServiziSurrexi>(ServiziSurrexi.spenti);

/// La chat, «Chiedi a Mira» in partita e il suo negozio.
bool get aethraDisponibile => serviziSurrexi.value.chat != 'spenta';

/// Enigma infinito e «Fai scrivere un caso»: compaiono da soli quando l'admin li accende (Mira attiva dietro le quinte).
bool get creazioniDisponibili => serviziSurrexi.value.creazioni;

/// La parte «Plus» del reparto «Monete e Plus» del negozio.
bool get plusDisponibile => serviziSurrexi.value.plus != 'spenta';

/// Prezzo di Allusive Plus per 30 giorni pagato con le monete (eco/config.js PLUS_MONETE).
const plusMonetePrezzo = 10000;

String get messaggioViaggioAethra => tr('Dalla stella più lontana, Mira ha visto accendersi la tua costellazione. Sta seguendo quella luce. Continua a giocare: potresti essere tra i primi a incontrarla.');

// La guida si chiama Mira dal 26/12/2026. Testi già salvati (pagine del diario, messaggi, battute)
// possono ancora usare un nome precedente: si mostra sempre quello di adesso.
final _nomiPrecedenti = RegExp(r'(?<!@)\b(?:Surrexi|Aethra|Aehtra|Aetrha|Aertha|Aetra|Ahetra|Aeithra|Aehthra|Sureksi)\b', caseSensitive: false);
String testoDellaGuida(String testo) => testo.replaceAll(_nomiPrecedenti, tr('Mira'));
