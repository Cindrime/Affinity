/// Versione SENZA pubblicità di annunci_admob.dart, per le build App Store con «Guadagni» spento.
/// pubblica-store (input «pubblicita» = false) la copia al posto di annunci.dart e toglie dal pubspec
/// google_mobile_ads e app_tracking_transparency: nessun SDK di annunci, nessun framework ATT,
/// nessuna richiesta di tracciamento. Stessa interfaccia, non fa niente.
class Annunci {
  static const bool presenti = false;
  static Future<void> consenso() async {}
  static Future<bool> puoChiedere() async => false;
  static Future<void> inizializza() async {}
  static Future<bool> opzioniPrivacyRichieste() async => false;
  static Future<void> mostraOpzioniPrivacy() async {}
  static Future<void> chiediTracciamento() async {}
  static void caricaVideo(String unita, void Function(Object? annuncio) fatto) => fatto(null);
  static Future<bool> mostraVideo(Object annuncio) async => false;
  static void caricaInterstiziale(String unita, void Function(Object? annuncio) fatto) => fatto(null);
  static Future<bool> mostraInterstiziale(Object annuncio) async => false;
}
