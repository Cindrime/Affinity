import 'dart:convert';

import 'account.dart';
import 'dati.dart';
import 'lingua.dart';

typedef EsitoRuota = ({String chiave, int indice, int compensazione});
typedef RispostaRuota = ({EsitoRuota? esito, String? errore});

/// Una sola richiesta in corso per profilo. La chiave resta sul telefono fino
/// alla fine della presentazione. Il premio e la sua ricevuta, invece, entrano
/// nello stesso salvataggio, così riprendere l'animazione non paga due volte.
class GiriRuota {
  GiriRuota(this.gioco);
  final Gioco gioco;

  String get profilo =>
      gioco.account.registrato ? 'account-${gioco.account.codice}' : 'ospite';
  String get _posto => 'affinity-ruota-in-corso-$profilo';
  String? get _richiesta => gioco.prefs.getString(_posto);
  bool get inAttesa => _richiesta != null;
  static const _ricevuta = 'ricevutaRuota';
  static RispostaRuota _errore([String? messaggio]) => (
        esito: null,
        errore: messaggio ?? tr('Ruota non raggiungibile. Riprova.')
      );

  Future<RispostaRuota> gira({
    required bool gratis,
    required int Function() estrai,
    required List<void Function(Progressi)> premi,
  }) async {
    final account = gioco.account;
    final online = account.registrato && account.economiaAttiva;
    // Senza un'identità stabile non si può attribuire la ricevuta.
    if (inAttesa || (account.registrato && account.codice.isEmpty))
      return _errore();
    final posto = _posto;
    final dati = {
      'chiave': Account.nuovaChiave(),
      'online': online,
      'gratis': gratis,
      'giorno': Progressi.giorno(DateTime.now()),
    };
    final richiesta = jsonEncode(dati);
    final salvata = await gioco.prefs.setString(posto, richiesta);
    if (!salvata || posto != _posto || richiesta != _richiesta)
      return _errore();
    return _concludi(dati, richiesta, premi, estrai: estrai);
  }

  Future<RispostaRuota> recupera(List<void Function(Progressi)> premi) async {
    final richiesta = _richiesta;
    if (richiesta == null) return _errore();
    final dati = jsonDecode(richiesta) as Map<String, dynamic>;
    return _concludi(dati, richiesta, premi);
  }

  Future<RispostaRuota> _concludi(Map<String, dynamic> dati, String richiesta,
      List<void Function(Progressi)> premi,
      {int Function()? estrai}) async {
    final posto = _posto;
    final p = gioco.progressi;
    final chiave = dati['chiave'] as String;
    final gratis = dati['gratis'] == true;
    final ricevuta = p.modi[_ricevuta];
    if (ricevuta is Map && ricevuta['chiave'] == chiave) {
      final i = ricevuta['indice'];
      if (i is! int || i < 0 || i >= premi.length) return _errore();
      // Anche se il salvataggio precedente era stato interrotto, attendere
      // quello corrente prima di consentire la rimozione della chiave.
      await p.salva(verificaScrittura: true);
      return (
        esito: (
          chiave: chiave,
          indice: i,
          compensazione: ricevuta['compensazione'] as int
        ),
        errore: null
      );
    }

    late final int indice;
    int compensazione = 0;
    if (dati['online'] == true) {
      final account = gioco.account;
      final verifica = estrai == null;
      final r = await account.richiestaRuota(verifica
          ? {'verificaChiave': chiave}
          : {
              'chiave': chiave,
              'gratis': gratis,
              'possiede': [if (p.posseduti.contains('galassia')) 'galassia']
            });
      if (posto != _posto || richiesta != _richiesta) return _errore();
      final server = r.risposta;
      if (server == null) {
        // Un vecchio server non riconosce le verifiche. La chiave resta
        // disponibile fino all'aggiornamento senza autorizzare altri addebiti.
        if (r.rifiutato && !verifica) {
          // Il saldo può essere cambiato su un altro dispositivo.
          if (r.saldoRifiuto != null) account.applicaSaldo(r.saldoRifiuto);
          await gioco.prefs.remove(posto);
        }
        return _errore(r.errore);
      }
      if (server['assente'] == true) return _annulla();
      final i = server['indice'], saldo = server['saldo'];
      if (i is! int ||
          i < 0 ||
          i >= premi.length ||
          saldo is! Map ||
          saldo['monete'] is! int) return _errore();
      indice = i;
      if (i == 7) compensazione = (server['monete'] as num? ?? 0).toInt();
      final gettoni = (server['gettoni'] as num? ?? 0).toInt();
      final scudi = (server['scudi'] as num? ?? 0).toInt();
      // Un altro rientro può aver già concluso questo stesso giro.
      final attuale = p.modi[_ricevuta];
      if (attuale is Map && attuale['chiave'] == chiave) {
        return recupera(premi);
      }
      account.applicaSaldoRuota(saldo);
      p.gettoni += gettoni;
      p.scudi = (p.scudi + scudi).clamp(0, Progressi.maxScudi);
      if (server['oggetto'] == 'galassia') p.posseduti.add('galassia');
    } else {
      // Se il sistema si è fermato prima dell'unico salvataggio locale
      // non sono stati registrati né il premio né il costo.
      if (estrai == null || (!gratis && p.monete < 50)) return _annulla();
      indice = estrai();
      if (indice == 7 && p.posseduti.contains('galassia')) compensazione = 500;
      if (!gratis) p.monete -= 50;
      premi[indice](p);
    }

    if (gratis) p.ruotaGiorno = dati['giorno'] as String;
    p.modi[_ricevuta] = {
      'chiave': chiave,
      'indice': indice,
      'compensazione': compensazione
    };
    await p.salva(verificaScrittura: true);
    return (
      esito: (chiave: chiave, indice: indice, compensazione: compensazione),
      errore: null
    );
  }

  Future<RispostaRuota> _annulla() async {
    await gioco.prefs.remove(_posto);
    return _errore(tr('Giro non effettuato. Puoi riprovare.'));
  }

  Future<void> mostrato(EsitoRuota esito) async {
    final richiesta = _richiesta;
    if (richiesta == null) return;
    final ricevuta = gioco.progressi.modi[_ricevuta];
    if (ricevuta is Map &&
        ricevuta['chiave'] == esito.chiave &&
        esito.chiave == jsonDecode(richiesta)['chiave']) {
      await gioco.prefs.remove(_posto);
    }
  }
}
