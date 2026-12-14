import 'dart:async';
import 'dart:io';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Unico punto dell'app che tocca l'SDK della pubblicità (Google AdMob + consenso UMP) e il permesso
/// di tracciamento di Apple (ATT). Pubblicita usa solo questa classe.
///
/// Nelle build per l'App Store SENZA pubblicità (pubblica-store, «pubblicita» = false: Guadagni spento,
/// niente partita IVA) questo file viene sostituito da annunci_spenti.dart e i due pacchetti tolti dal
/// pubspec: così nell'app non entra il framework AppTrackingTransparency (Apple, Guideline 2.1, 14/12/2026).
class Annunci {
  static const bool presenti = true;

  static Future<void> consenso() {
    final fatto = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) {
        if (!fatto.isCompleted) fatto.complete();
      }),
      (_) {
        if (!fatto.isCompleted) fatto.complete();
      },
    );
    return fatto.future.timeout(const Duration(seconds: 20), onTimeout: () {});
  }

  static Future<bool> puoChiedere() => ConsentInformation.instance.canRequestAds();

  static Future<void> inizializza() async {
    await MobileAds.instance.initialize();
  }

  static Future<bool> opzioniPrivacyRichieste() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() == PrivacyOptionsRequirementStatus.required;

  static Future<void> mostraOpzioniPrivacy() {
    final fatto = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((_) {
      if (!fatto.isCompleted) fatto.complete();
    });
    return fatto.future;
  }

  /// Richiesta ATT (solo iPhone, una volta). Chi chiama controlla che la scritta sia nella build.
  static Future<void> chiediTracciamento() async {
    if (!Platform.isIOS) return;
    if (await AppTrackingTransparency.trackingAuthorizationStatus == TrackingStatus.notDetermined) {
      await AppTrackingTransparency.requestTrackingAuthorization();
    }
  }

  static void caricaVideo(String unita, void Function(Object? annuncio) fatto) {
    RewardedAd.load(
      adUnitId: unita,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => fatto(ad),
        onAdFailedToLoad: (_) => fatto(null),
      ),
    );
  }

  /// Mostra il video; true se il giocatore l'ha guardato fino al premio. L'annuncio viene chiuso.
  static Future<bool> mostraVideo(Object annuncio) async {
    final ad = annuncio as RewardedAd;
    final esito = Completer<bool>();
    var premio = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!esito.isCompleted) esito.complete(premio);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!esito.isCompleted) esito.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, __) => premio = true);
    return esito.future;
  }

  static void caricaInterstiziale(String unita, void Function(Object? annuncio) fatto) {
    InterstitialAd.load(
      adUnitId: unita,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => fatto(ad),
        onAdFailedToLoad: (_) => fatto(null),
      ),
    );
  }

  static Future<bool> mostraInterstiziale(Object annuncio) async {
    final ad = annuncio as InterstitialAd;
    final fine = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!fine.isCompleted) fine.complete(true);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!fine.isCompleted) fine.complete(false);
      },
    );
    try {
      await ad.show();
    } catch (_) {
      if (!fine.isCompleted) fine.complete(false);
    }
    return fine.future.timeout(const Duration(minutes: 3), onTimeout: () => false);
  }
}
