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
  final _inVerifica = <String>{};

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

  AcquistiPlus(this.account);

  Future<void> carica() async {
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
    final sessione = account.token;
    final (stato, _) = await account.acc('aethra-stato');
    if (account.token != sessione) return;
    attivo = stato?['inclusoInPlus'] == true;
    pubblicita?.plusAttivo = attivo;
    final (pub, _) = await account.acc('pubblicita-stato');
    if (account.token != sessione) return;
    if (pub?['senzaPubblicita'] == true) await pubblicita?.segnaSenzaPubblicita(true);
    notifyListeners();
    if (kIsWeb || !Platform.isIOS || !Pubblicita.guadagniAccesi) return;

    final (pagamenti, _) = await account.acc('prodotti');
    if (account.token != sessione || pagamenti?['attivi'] != true) return;
    final conto = pagamenti?['contoApple'] as String?;
    if (conto == null) return;
    try {
      final store = InAppPurchase.instance;
      if (!await store.isAvailable() || account.token != sessione) return;
      final risposta = await store.queryProductDetails({prodottoId, senzaPubblicitaId, for (final p in Acquisti.pacchetti) p.id});
      if (account.token != sessione) return;
      _contoApple = conto;
      ripristinabile = true;
      prodotto = risposta.productDetails.where((d) => d.id == prodottoId).firstOrNull;
      prodottoSenzaPubblicita = risposta.productDetails.where((d) => d.id == senzaPubblicitaId).firstOrNull;
      pacchetti = {for (final d in risposta.productDetails) if (d.id != prodottoId && d.id != senzaPubblicitaId) d.id: d};
      _ricevute ??= store.purchaseStream.listen(
        (ricevute) => unawaited(_verifica(ricevute)),
        onError: (Object _) =>
            _fine(tr('App Store non disponibile. Riprova tra poco.')),
      );
      notifyListeners();
    } catch (_) {
      _fine(tr('App Store non disponibile. Riprova tra poco.'));
    }
  }

  Future<void> compra() async {
    final articolo = prodotto, conto = _contoApple;
    if (serviziSurrexi.value.plus != 'soldi' || articolo == null || conto == null || occupato || attivo) return;
    occupato = true;
    avviso = null;
    notifyListeners();
    try {
      final avviato = await InAppPurchase.instance.buyNonConsumable(
        purchaseParam:
            PurchaseParam(productDetails: articolo, applicationUserName: conto),
      );
      if (!avviato) _fine(tr('Acquisto non avviato. Riprova tra poco.'));
    } catch (_) {
      _fine(tr('Impossibile avviare l’acquisto.'));
    }
  }

  /// Pass e messaggi di Surrexi con soldi veri (quando l'admin ha messo la chat su «soldi»).
  /// Il risultato arriva da StoreKit e viene verificato dal server come gli altri acquisti.
  Future<String?> compraSurrexi(String prodottoApple) async {
    if (serviziSurrexi.value.chat != 'soldi') return tr('Ora Surrexi non si compra con l’App Store.');
    if (kIsWeb || !Platform.isIOS) return tr('Disponibile solo su iPhone.');
    if (_contoApple == null) await carica();
    final conto = _contoApple;
    if (conto == null) return tr('Non disponibile finché l’App Store non è pronto.');
    if (occupato) return null;
    try {
      final risposta = await InAppPurchase.instance.queryProductDetails({prodottoApple});
      final articolo = risposta.productDetails.firstOrNull;
      if (articolo == null) return tr('Questo acquisto non è ancora disponibile sull’App Store.');
      occupato = true;
      avviso = null;
      notifyListeners();
      final avviato = await InAppPurchase.instance.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: articolo, applicationUserName: conto),
      );
      if (!avviato) _fine(tr('Acquisto non avviato. Riprova tra poco.'));
      return null;
    } catch (_) {
      _fine();
      return tr('Impossibile avviare l’acquisto.');
    }
  }

  /// Prezzo del pacchetto come lo mostra l'App Store (null se il pacchetto non si può comprare ora).
  String? prezzoPacchetto(String id) => pacchetti[id]?.price;

  /// Compra un pacchetto di monete con l'App Store. Le monete arrivano solo dopo la verifica del server.
  Future<String?> compraMonete(String id) async {
    if (kIsWeb || !Platform.isIOS) return tr('Disponibile solo su iPhone.');
    if (_contoApple == null) await carica();
    final articolo = pacchetti[id], conto = _contoApple;
    if (articolo == null || conto == null) return tr('Questo acquisto non è ancora disponibile sull’App Store.');
    if (occupato) return null;
    occupato = true;
    avviso = null;
    notifyListeners();
    try {
      final avviato = await InAppPurchase.instance.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: articolo, applicationUserName: conto),
      );
      if (!avviato) _fine(tr('Acquisto non avviato. Riprova tra poco.'));
      return null;
    } catch (_) {
      _fine();
      return tr('Impossibile avviare l’acquisto.');
    }
  }

  /// Compra «Togli pubblicità» (acquisto unico). Vale dopo la verifica del server, anche con «Ripristina acquisti».
  Future<String?> compraSenzaPubblicita() async {
    if (kIsWeb || !Platform.isIOS) return tr('Disponibile solo su iPhone.');
    if (!account.registrato) return tr('Accedi al tuo profilo per comprare: così l’acquisto resta tuo anche su un altro telefono.');
    if (_contoApple == null) await carica();
    final articolo = prodottoSenzaPubblicita, conto = _contoApple;
    if (articolo == null || conto == null) return tr('Questo acquisto non è ancora disponibile sull’App Store.');
    if (occupato) return null;
    occupato = true;
    avviso = null;
    notifyListeners();
    try {
      final avviato = await InAppPurchase.instance.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: articolo, applicationUserName: conto),
      );
      if (!avviato) _fine(tr('Acquisto non avviato. Riprova tra poco.'));
      return null;
    } catch (_) {
      _fine();
      return tr('Impossibile avviare l’acquisto.');
    }
  }

  Future<void> ripristina() async {
    if (!ripristinabile || occupato || _ripristinoInCorso) return;
    _ripristinoInCorso = true;
    try {
      avviso = tr('Ripristino acquisti in corso…');
      notifyListeners();
      await InAppPurchase.instance
          .restorePurchases(applicationUserName: _contoApple);
    } catch (_) {
      _fine(tr('Impossibile ripristinare l’acquisto.'));
    } finally {
      _ripristinoInCorso = false;
    }
  }

  Future<void> _verifica(List<PurchaseDetails> ricevute) async {
    if (ricevute.isEmpty && avviso == tr('Ripristino acquisti in corso…')) {
      _fine(tr('Non risultano abbonamenti da ripristinare.'));
      return;
    }
    for (final ricevuta in ricevute) {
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
          if (!_inVerifica.add(transazione)) continue;
          final sessione = account.token;
          try {
            final (esito, errore) = await account
                .acc('acquisto-verifica', {'transazione': transazione});
            if (esito?['ok'] != true) {
              _fine(errore ??
                  tr('Verifica non disponibile. Usa Ripristina acquisti per riprovare.'));
              continue;
            }
            if (ricevuta.pendingCompletePurchase)
              await InAppPurchase.instance.completePurchase(ricevuta);
            if (sessione != account.token) return;
            if (surrexi) {
              _fine(tr('Fatto: acquisto per Surrexi ricevuto.'));
              continue;
            }
            if (senzaPub) {
              await pubblicita?.segnaSenzaPubblicita(true);
              _fine(tr('Fatto: niente più pubblicità tra una partita e l’altra. Grazie!'));
              continue;
            }
            if (monete) {
              account.applicaSaldo(esito?['saldo']);
              _fine(tr('+{n} monete!', {'n': (esito?['monete'] as num? ?? 0).toInt()}));
              continue;
            }
            final (stato, _) = await account.acc('aethra-stato');
            if (sessione != account.token) return;
            attivo = stato?['inclusoInPlus'] == true;
            _fine(attivo
                ? tr('Allusive Plus è attivo.')
                : tr('Nessun abbonamento attivo trovato.'));
          } catch (_) {
            _fine(
                tr('Verifica non disponibile. Usa Ripristina acquisti per riprovare.'));
          } finally {
            _inVerifica.remove(transazione);
          }
      }
    }
  }

  void _fine([String? messaggio]) {
    occupato = false;
    avviso = messaggio;
    notifyListeners();
  }

  @override
  void dispose() {
    _ricevute?.cancel();
    super.dispose();
  }
}
