import 'dart:async';

import 'package:aehtra_core/aehtra_core.dart';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/acquisti_plus.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/dati_account.dart';
import 'package:affinity/servizi/pubblicita.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Negozio extends Fake implements InAppPurchase {
  final notifiche =
      StreamController<List<PurchaseDetails>>.broadcast(sync: true);
  final concluse = <String>[];
  bool fallisce = false;
  void Function()? alCatalogo;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => notifiche.stream;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async {
    alCatalogo?.call();
    return ProductDetailsResponse(
        productDetails: [], notFoundIDs: ids.toList());
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    if (fallisce) throw StateError('StoreKit interrotto');
    concluse.add(purchase.purchaseID!);
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    notifiche.add([]);
  }
}

class _Disco extends Fake implements SharedPreferences {
  final valori = <String, String>{DatiAccount.kProprietario: 'A'};
  Completer<bool>? conferma;

  @override
  String? getString(String key) => valori[key];

  @override
  Future<bool> setString(String key, String value) async {
    final attesa = conferma;
    if (attesa != null && !await attesa.future) return false;
    valori[key] = value;
    return true;
  }
}

// Account, applicazione del saldo e serializzazione sono quelli dell'app.
// Simuliamo solo il confine HTTP, il supporto di scrittura e lo store.
class _Profilo extends Account {
  _Profilo(this.disco)
      : super(disco, Server(base: 'https://prova.invalid'), Progressi(disco)) {
    token = codice = 'A';
    progressi.dopoSalvataggio = () => saldi.add(progressi.monete);
  }

  final _Disco disco;
  final invii = <String>[];
  final saldi = <int>[];
  late Future<Map<String, dynamic>?> Function(String) verifica;

  @override
  Future<(Map<String, dynamic>?, String?)> acc(String rotta,
      [Map<String, dynamic>? dati]) async {
    if (rotta == 'prodotti')
      return (<String, dynamic>{'attivi': true, 'contoApple': token}, null);
    if (rotta == 'acquisto-verifica') {
      final id = dati!['transazione'] as String;
      invii.add(id);
      return (await verifica(id), null);
    }
    return (<String, dynamic>{}, null);
  }
}

PurchaseDetails _ricevuta(String id,
        {PurchaseStatus stato = PurchaseStatus.purchased}) =>
    PurchaseDetails(
        productID: 'monete_1000',
        purchaseID: id,
        status: stato,
        transactionDate: null,
        verificationData: PurchaseVerificationData(
            localVerificationData: '',
            serverVerificationData: '',
            source: 'simulata'))
      ..pendingCompletePurchase = true;

Map<String, dynamic> _esito(int saldo, {bool duplicato = false}) => {
      'ok': true,
      'prodotto': 'monete_1000',
      'monete': 1000,
      'saldo': {'monete': saldo},
      'duplicato': duplicato
    };

Future<void> _turno() => Future<void>.delayed(Duration.zero);

void main() {
  late _Profilo profilo;
  late _Negozio store;
  late AcquistiPlus acquisti;
  late bool precedente;

  setUp(() {
    precedente = Pubblicita.guadagniAccesi;
    Pubblicita.guadagniAccesi = true;
    profilo = _Profilo(_Disco());
    store = _Negozio();
    acquisti = AcquistiPlus.conNegozio(profilo, store);
  });

  tearDown(() async {
    Pubblicita.guadagniAccesi = precedente;
    acquisti.dispose();
    await store.notifiche.close();
  });

  for (final accetta in [true, false]) {
    test('Economia in ripristino, StoreKit attende la scrittura ($accetta)',
        () async {
      final disco = profilo.disco;
      final scrittura = disco.conferma = Completer<bool>();
      profilo.verifica = (_) async => _esito(1120);
      await acquisti.carica();
      expect(profilo.economiaAttiva, isFalse);
      store.notifiche.add([_ricevuta('10011')]);
      await _turno();
      expect(profilo.economiaAttiva, isTrue);
      expect(profilo.progressi.monete, 1120);
      expect(profilo.saldi, isEmpty);
      expect(store.concluse, isEmpty);
      scrittura.complete(accetta);
      await _turno();
      if (!accetta) {
        expect(store.concluse, isEmpty);
        expect(profilo.saldi, isEmpty);
        expect(acquisti.avviso, isNot(contains('+')));
        disco.conferma = null;
        profilo.verifica = (_) async => _esito(1120, duplicato: true);
        await acquisti.ripristina();
        await _turno();
      }
      expect(profilo.saldi, [1120]);
      expect(Progressi(disco).monete, 1120);
      expect(store.concluse, ['10011']);
    });
  }

  test(
      'Cambio del proprietario locale durante la verifica sospende la chiusura',
      () async {
    profilo.verifica = (_) async => _esito(1120);
    await acquisti.carica();
    profilo.disco.valori[DatiAccount.kProprietario] = 'B';
    store.notifiche.add([_ricevuta('10012')]);
    await _turno();
    expect(store.concluse, isEmpty);
    expect(profilo.saldi, isEmpty);
    expect(profilo.economiaAttiva, isFalse);
  });

  test(
      'Consegna durante il catalogo, perdita di rete, recupero anche dei consumabili',
      () async {
    profilo.verifica = (_) async => null;
    store.alCatalogo = () => store.notifiche.add([_ricevuta('10001')]);
    await acquisti.carica();
    await _turno();
    expect(profilo.invii, ['10001']);
    expect(store.concluse, isEmpty);
    expect(profilo.saldi, isEmpty);
    profilo.verifica = (_) async => _esito(1120, duplicato: true);
    await acquisti.ripristina();
    await _turno();
    expect(profilo.invii, ['10001', '10001']);
    expect(store.concluse, ['10001']);
    expect(profilo.saldi, [1120]);
    expect(acquisti.avviso, isNot(contains('+')));
  });

  test(
      'StoreKit interrotto dopo la conferma, il saldo viene sostituito senza sommare',
      () async {
    await acquisti.carica();
    profilo.verifica = (_) async => _esito(1120);
    store.fallisce = true;
    store.notifiche.add([_ricevuta('10002')]);
    await _turno();
    expect(profilo.saldi, [1120]);
    expect(store.concluse, isEmpty);
    profilo.verifica = (_) async => _esito(1100, duplicato: true);
    store.fallisce = false;
    await acquisti.carica();
    await _turno();
    expect(profilo.saldi, [1120, 1100]);
    expect(store.concluse, ['10002']);
    expect(acquisti.avviso, isNot(contains('+')));
  });

  test('Due invii contemporanei e due riconsegne, nessun saldo fuori ordine',
      () async {
    final primo = Completer<Map<String, dynamic>>();
    profilo.verifica =
        (id) async => id == '10003' ? await primo.future : _esito(2120);
    await acquisti.carica();
    store.notifiche.add([_ricevuta('10003')]);
    store.notifiche.add([_ricevuta('10004'), _ricevuta('10003')]);
    store.notifiche.add([_ricevuta('10004')]);
    await _turno();
    expect(profilo.invii, ['10003']);
    primo.complete(_esito(1120));
    await _turno();
    expect(profilo.saldi, [1120, 2120]);
    expect(store.concluse, ['10003', '10004']);
    expect(profilo.invii, ['10003', '10004']);
  });

  test(
      'Risposta tardiva per A dopo accesso di B, nessun completamento o notifica per B',
      () async {
    final prima = Completer<Map<String, dynamic>>();
    profilo.verifica = (_) async => prima.future;
    await acquisti.carica();
    store.notifiche.add([_ricevuta('10005'), _ricevuta('10006')]);
    await _turno();
    profilo.token = 'B';
    await acquisti.carica();
    prima.complete(_esito(1120));
    await _turno();
    expect(store.concluse, isEmpty);
    expect(profilo.saldi, isEmpty);
    expect(profilo.invii, ['10005']);
    expect(acquisti.avviso, isNull);
    expect(acquisti.occupato, isFalse);
  });

  test(
      'Articolo diverso, saldo assente e ripristino consumabili non chiudono le ricevute',
      () async {
    await acquisti.carica();
    profilo.verifica = (id) async => id == '10007'
        ? (_esito(1120)..['prodotto'] = 'monete_3300')
        : (_esito(1120)..remove('saldo'));
    store.notifiche.add([
      _ricevuta('10007'),
      _ricevuta('10008'),
      _ricevuta('10009', stato: PurchaseStatus.restored)
    ]);
    await _turno();
    expect(store.concluse, isEmpty);
    expect(profilo.saldi, isEmpty);
    expect(profilo.invii, ['10007', '10008']);
  });

  test(
      'Dopo la chiusura solo la riconsegna dello store può chiudere la ricevuta',
      () async {
    final vecchia = Completer<Map<String, dynamic>>();
    profilo.verifica = (_) async => vecchia.future;
    await acquisti.carica();
    store.notifiche.add([_ricevuta('10010')]);
    await _turno();
    acquisti.dispose();
    acquisti = AcquistiPlus.conNegozio(profilo, store);
    profilo.verifica = (_) async => _esito(1120, duplicato: true);
    store.alCatalogo = () => store.notifiche.add([_ricevuta('10010')]);
    await acquisti.carica();
    await _turno();
    vecchia.complete(_esito(1120));
    await _turno();
    expect(store.concluse, ['10010']);
    expect(profilo.saldi, [1120]);
    expect(profilo.invii, ['10010', '10010']);
  });
}
