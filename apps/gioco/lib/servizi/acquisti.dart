import 'lingua.dart';
/// Un pacchetto di monete in vendita.
class Pacchetto {
  final String id;
  final int monete;
  final int bonus;
  final String prezzo;
  final String? _etichetta;
  const Pacchetto(this.id, this.monete, this.prezzo, {this.bonus = 0, String? etichetta}) : _etichetta = etichetta;
  String? get etichetta { final e = _etichetta; return e == null ? null : tr(e); }
  int get totale => monete + bonus;
}

/// Pacchetti di monete con soldi veri.
///
/// Il pagamento vero passa da StoreKit ([AcquistiPlus.compraMonete]) e il server accredita le
/// monete dopo aver verificato la transazione con Apple (eco/pagamenti.js). La vecchia
/// «modalità prova» (monete gratis) è spenta: un'app sullo store non può regalare ciò che vende.
/// [prezzo] qui è solo di riserva: a schermo si usa quello dell'App Store, nella valuta del giocatore.
class Acquisti {
  final bool modalitaProva = false;

  // stessi ID dei prodotti da creare in App Store Connect (e di eco/config.js sul server): circa 1.000 monete = 1 €
  // no-tr: inizio (nomi tradotti dove si mostrano)
  static const pacchetti = [
    Pacchetto('monete_1000', 1000, '0,99 €'),
    Pacchetto('monete_3300', 3000, '2,99 €', bonus: 300, etichetta: 'Popolare'),
    Pacchetto('monete_6000', 5000, '4,99 €', bonus: 1000),
    Pacchetto('monete_13000', 10000, '9,99 €', bonus: 3000, etichetta: 'Miglior valore'),
  ];
  // no-tr: fine

  /// Compra un pacchetto. Restituisce le monete ricevute (0 se annullato).
  Future<int> compra(Pacchetto p) async {
    if (modalitaProva) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return p.totale;
    }
    return 0;
  }
}
