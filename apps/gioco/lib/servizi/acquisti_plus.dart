import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'account.dart';
import 'disponibilita_aethra.dart';
import 'acquisti.dart';
import 'lingua.dart';
import 'pubblicita.dart';

/// Allusive Plus usa StoreKit e diventa attivo soltanto dopo la verifica del server.
class AcquistiPlus extends ChangeNotifier {
  static const prodottoId = 'affinity_plus_mensile';
  /// Acquisto unico «Togli pubblicità» (niente interstiziali; i video con premio restano).
  static const senzaPubblicitaId = 'allusive_senza_pubblicita';
  final Account account;
  /// Per dire alla pubblicità se c'è Plus o «Togli pubblicità» (lo collega Gioco).
  Pubblicita? pubblicita;
  StreamSubscription<List<PurchaseDetails>>? _ricevute;
  // Le ricevute non concluse restano anche nella coda di StoreKit. Questa
  // copia consente di riprovare senza chiudere l'app o chiedere un nuovo addebito.
  final _sospese = <String, PurchaseDetails>{};
  final _concluse = <String>{};
  Future<void> _fila = Future.value();
  String? _profilo;
  bool _chiuso = false;
  final InAppPurchase? _storeProva;
  InAppPurchase get _store => _storeProva ?? InAppPurchase.instance;
  bool get _suApple => _storeProva != null || (!kIsWeb && Platform.isIOS);
  bool _corrente(String? sessione) =>
      !_chiuso && sessione != null && sessione == account.token && sessione == _profilo;

  ProductDetails? prodotto;
  ProductDetails? prodottoSenzaPubblicita;
  /// Pacchetti di monete come li vende l'App Store (prezzo nella valuta del giocatore).
  Map<String, ProductDetails> pacchetti = {};
  bool attivo = false;
  bool occupato = false;
  bool ripristinabile = false;
  String? avviso;
  String? _contoApple;
  bool _ripristinoInCorso = false;

  AcquistiPlus(this.account) : _storeProva = null;

  @visibleForTesting
  AcquistiPlus.conNegozio(this.account, InAppPurchase negozio) : _storeProva = negozio;

  Future<void> carica() async {
    if (_chiuso) return;
    final sessione = account.token;
    if (_profilo != sessione) {
      _profilo = sessione;
      unawaited(_ricevute?.cancel());
      _ricevute = null;
      _fila = Future.value();
      _sospese.clear();
      _concluse.clear();
      occupato = _ripristinoInCorso = false;
      avviso = null;
    }
    prodotto = null;
    prodottoSenzaPubblicita = null;
    pacchetti = {};
    ripristinabile = false;
    _contoApple = null;
    attivo = false;
    if (!account.registrato) {
      notifyListeners();
      return;
    }
    final (stato, _) = await account.acc('aethra-stato');
    if (!_corrente(sessione)) return;
    attivo = stato?['inclusoInPlus'] == true;
    pubblicita?.plusAttivo = attivo;
    final (pub, _) = await account.acc('pubblicita-stato');
    if (!_corrente(sessione)) return;
    if (pub?['senzaPubblicita'] == true) await pubblicita?.segnaSenzaPubblicita(true);
    if (!_corrente(sessione)) return;
    notifyListeners();
    if (!_suApple || !Pubblicita.guadagniAccesi) return;

    final (pagamenti, _) = await account.acc('prodotti');
    if (!_corrente(sessione) || pagamenti?['attivi'] != true) return;
    final conto = pagamenti?['contoApple'] as String?;
    if (conto == null) return;
    try {
      final store = _store;
      if (!await store.isAvailable() || !_corrente(sessione)) return;
      // Una risposta lenta o un errore del catalogo non deve perdere la
      // riconsegna delle transazioni della sessione precedente.
      _ricevute ??= store.purchaseStream.listen(
        (ricevute) => unawaited(_accoda(ricevute, sessione)),
        onError: (Object _) {
          if (_corrente(sessione)) _fine(tr('App Store non disponibile. Riprova tra poco.'));
        },
      );
      if (_sospese.isNotEmpty) await _accoda(_sospese.values.toList(), sessione);
      if (!_corrente(sessione)) return;
      final risposta = await store.queryProductDetails({prodottoId, senzaPubblicitaId, for (final p in Acquisti.pacchetti) p.id});
      if (!_corrente(sessione)) return;
      _contoApple = conto;
      ripristinabile = true;
      prodotto = risposta.productDetails.where((d) => d.id == prodottoId).firstOrNull;
      prodottoSenzaPubblicita = risposta.productDetails.where((d) => d.id == senzaPubblicitaId).firstOrNull;
      pacchetti = {for (final d in risposta.productDetails) if (d.id != prodottoId && d.id != senzaPubblicitaId) d.id: d};
      notifyListeners();
    } catch (_) {
      if (_corrente(sessione)) _fine(tr('App Store non disponibile. Riprova tra poco.'));
    }
  }

  Future<void> compra() async {
    final sessione = _profilo;
    final articolo = prodotto, conto = _contoApple;
    if (!_corrente(sessione)) return;
    if (serviziSurrexi.value.plus != 'soldi' || articolo == null || conto == null || occupato || _ripristinoInCorso || attivo) return;
    occupato = true;
    avviso = null;
    notifyListeners();
    try {
      final avviato = await _store.buyNonConsumable(
        purchaseParam:
            PurchaseParam(productDetails: articolo, applicationUserName: conto),
      );
      if (_corrente(sessione) && !avviato) _fine(tr('Acquisto non avviato. Riprova tra poco.'));
    } catch (_) {
      if (_corrente(sessione)) _fine(tr('Impossibile avviare l’acquisto.'));
    }
  }

  /// Pass e messaggi di Mira con soldi veri (quando l'admin ha messo la chat su «soldi»).
  /// Il risultato arriva da StoreKit e viene verificato dal server come gli altri acquisti.
  Future<String?> compraSurrexi(String prodottoApple) async {
    if (serviziSurrexi.value.chat != 'soldi') return tr('Ora Mira non si compra con l’App Store.');
    if (!_suApple) return tr('Disponibile solo su iPhone.');
    final sessione = account.token;
    if (_contoApple == null || !_corrente(sessione)) await carica();
    if (!_corrente(sessione)) return tr('Non disponibile finché l’App Store non è pronto.');
    final conto = _contoApple;
    if (conto == null) return tr('Non disponibile finché l’App Store non è pronto.');
    if (occupato || _ripristinoInCorso) return null;
    try {
      final risposta = await _store.queryProductDetails({prodottoApple});
      if (!_corrente(sessione) || _contoApple != conto || occupato || _ripristinoInCorso) return null;
      final articolo = risposta.productDetails.where((p) => p.id == prodottoApple).firstOrNull;
      if (articolo == null) return tr('Questo acquisto non è ancora disponibile sull’App Store.');
      occupato = true;
      avviso = null;
      notifyListeners();
      final avviato = await _store.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: articolo, applicationUserName: conto),
      );
      if (_corrente(sessione) && !avviato) _fine(tr('Acquisto non avviato. Riprova tra poco.'));
      return null;
    } catch (_) {
      if (!_corrente(sessione)) return null;
      _fine();
      return tr('Impossibile avviare l’acquisto.');
    }
  }

  /// Prezzo del pacchetto come lo mostra l'App Store (null se il pacchetto non si può comprare ora).
  String? prezzoPacchetto(String id) => pacchetti[id]?.price;

  /// Compra un pacchetto di monete con l'App Store. Le monete arrivano solo dopo la verifica del server.
  Future<String?> compraMonete(String id) async {
    if (!_suApple) return tr('Disponibile solo su iPhone.');
    final sessione = account.token;
    if (_contoApple == null || !_corrente(sessione)) await carica();
    if (!_corrente(sessione)) return tr('Non disponibile finché l’App Store non è pronto.');
    final articolo = pacchetti[id], conto = _contoApple;
    if (articolo == null || conto == null) return tr('Questo acquisto non è ancora disponibile sull’App Store.');
    if (occupato || _ripristinoInCorso) return null;
    occupato = true;
    avviso = null;
    notifyListeners();
    try {
      final avviato = await _store.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: articolo, applicationUserName: conto),
      );
      if (_corrente(sessione) && !avviato) _fine(tr('Acquisto non avviato. Riprova tra poco.'));
      return null;
    } catch (_) {
      if (!_corrente(sessione)) return null;
      _fine();
      return tr('Impossibile avviare l’acquisto.');
    }
  }

  /// Compra «Togli pubblicità» (acquisto unico). Vale dopo la verifica del server, anche con «Ripristina acquisti».
  Future<String?> compraSenzaPubblicita() async {
    if (!_suApple) return tr('Disponibile solo su iPhone.');
    if (!account.registrato) return tr('Accedi al tuo profilo per comprare: così l’acquisto resta tuo anche su un altro telefono.');
    final sessione = account.token;
    if (_contoApple == null || !_corrente(sessione)) await carica();
    if (!_corrente(sessione)) return tr('Non disponibile finché l’App Store non è pronto.');
    final articolo = prodottoSenzaPubblicita, conto = _contoApple;
    if (articolo == null || conto == null) return tr('Questo acquisto non è ancora disponibile sull’App Store.');
    if (occupato || _ripristinoInCorso) return null;
    occupato = true;
    avviso = null;
    notifyListeners();
    try {
      final avviato = await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: articolo, applicationUserName: conto),
      );
      if (_corrente(sessione) && !avviato) _fine(tr('Acquisto non avviato. Riprova tra poco.'));
      return null;
    } catch (_) {
      if (!_corrente(sessione)) return null;
      _fine();
      return tr('Impossibile avviare l’acquisto.');
    }
  }

  Future<void> ripristina() async {
    final sessione = _profilo;
    if (!_corrente(sessione) || !ripristinabile || occupato || _ripristinoInCorso) return;
    _ripristinoInCorso = true;
    try {
      avviso = tr('Ripristino acquisti in corso…');
      notifyListeners();
      // StoreKit ne ripristina solo alcuni tipi. Prima riproviamo anche le
      // ricevute dei consumabili già consegnate e rimaste senza conferma.
      if (_sospese.isNotEmpty) await _accoda(_sospese.values.toList(), sessione);
      if (_corrente(sessione)) await _store.restorePurchases(applicationUserName: _contoApple);
    } catch (_) {
      if (_corrente(sessione)) _fine(tr('Impossibile ripristinare l’acquisto.'));
    } finally {
      if (_corrente(sessione)) _ripristinoInCorso = false;
    }
  }

  // Il saldo restituito è assoluto. Due notifiche distinte dello store non
  // devono scavalcarsi e applicare per ultima una ricevuta più vecchia.
  Future<void> _accoda(List<PurchaseDetails> ricevute, String? sessione) {
    if (!_corrente(sessione)) return Future.value();
    return _fila = _fila.then((_) => _verifica(ricevute, sessione));
  }

  Future<void> _verifica(List<PurchaseDetails> ricevute, String? sessione) async {
    if (!_corrente(sessione)) return;
    if (ricevute.isEmpty && avviso == tr('Ripristino acquisti in corso…')) {
      _fine(tr('Non risultano abbonamenti da ripristinare.'));
      return;
    }
    for (final ricevuta in ricevute) {
      if (!_corrente(sessione)) return;
      final surrexi = ricevuta.productID.startsWith('aethra_');
      final monete = ricevuta.productID.startsWith('monete_');
      final senzaPub = ricevuta.productID == senzaPubblicitaId;
      if (ricevuta.productID != prodottoId && !surrexi && !monete && !senzaPub) continue;
      // le monete sono consumabili: un «ripristino» non le ridà (le ha già accreditate il server)
      if (monete && ricevuta.status == PurchaseStatus.restored) continue;
      switch (ricevuta.status) {
        case PurchaseStatus.pending:
          occupato = true;
          notifyListeners();
        case PurchaseStatus.canceled:
          _fine();
        case PurchaseStatus.error:
          _fine(tr('Acquisto non riuscito. Riprova tra poco.'));
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final transazione = ricevuta.purchaseID;
          if (!account.registrato || transazione == null) {
            _fine(tr('Accedi al tuo profilo e ripristina l’acquisto.'));
            continue;
          }
          if (_concluse.contains(transazione) && ricevuta.status == PurchaseStatus.purchased) continue;
          if (ricevuta.pendingCompletePurchase) _sospese[transazione] = ricevuta;
          try {
            final (esito, errore) = await account
                .acc('acquisto-verifica', {'transazione': transazione});
            if (!_corrente(sessione)) return;
            final saldo = esito?['saldo'];
            if (esito?['ok'] != true || esito?['prodotto'] != ricevuta.productID ||
                (monete && (saldo is! Map || saldo['monete'] is! int || esito?['monete'] is! int))) {
              _fine(errore ??
                  tr('Verifica non disponibile. Usa Ripristina acquisti per riprovare.'));
              continue;
            }
            // Applicare il saldo confermato prima della chiusura StoreKit.
            // Se la chiusura fallisce il reinvio conserva lo stesso ID.
            if (monete) {
              final salvato = await account.applicaSaldoAcquisto(saldo as Map);
              if (!_corrente(sessione)) return;
              if (!salvato) {
                _fine(tr('Verifica non disponibile. Usa Ripristina acquisti per riprovare.'));
                continue;
              }
            }
            if (ricevuta.pendingCompletePurchase) await _store.completePurchase(ricevuta);
            if (!_corrente(sessione)) return;
            _sospese.remove(transazione);
            _concluse.add(transazione);
            if (_concluse.length > 64) _concluse.remove(_concluse.first);
            if (surrexi) {
              _fine(tr('Fatto: acquisto per Mira ricevuto.'));
              continue;
            }
            if (senzaPub) {
              await pubblicita?.segnaSenzaPubblicita(true);
              if (!_corrente(sessione)) return;
              _fine(tr('Fatto: niente più pubblicità tra una partita e l’altra. Grazie!'));
              continue;
            }
            if (monete) {
              _fine(esito?['duplicato'] == true
                  ? "${tr('Monete')} · ${Lingua.numero((saldo as Map)['monete'])}"
                  : tr('+{n} monete!', {'n': esito?['monete']}));
              continue;
            }
            final (stato, _) = await account.acc('aethra-stato');
            if (!_corrente(sessione)) return;
            attivo = stato?['inclusoInPlus'] == true;
            _fine(attivo
                ? tr('Allusive Plus è attivo.')
                : tr('Nessun abbonamento attivo trovato.'));
          } catch (_) {
            if (_corrente(sessione)) _fine(
                tr('Verifica non disponibile. Usa Ripristina acquisti per riprovare.'));
          }
      }
    }
  }

  void _fine([String? messaggio]) {
    if (_chiuso) return;
    occupato = false;
    avviso = messaggio;
    notifyListeners();
  }

  @override
  void dispose() {
    _chiuso = true;
    _sospese.clear();
    _ricevute?.cancel();
    super.dispose();
  }
}
