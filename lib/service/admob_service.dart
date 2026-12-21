import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdmobService {
  static const String unitIdInterstitial = '';
  static const String unitIdAppOpen = '';

  /// Loads and displays one app open ad. Returns false if it cannot be shown.
  static Future<bool> showAppOpenAd() async {
    final adUnitId = appOpenAdUnitId;

    final AppOpenAd ad;
    try {
      ad = await _loadAppOpenAd(adUnitId);
    } catch (_) {
      return false;
    }

    final completion = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback<AppOpenAd>(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!completion.isCompleted) completion.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!completion.isCompleted) completion.complete(false);
      },
    );
    try {
      await ad.show();
    } catch (_) {
      ad.dispose();
      if (!completion.isCompleted) completion.complete(false);
    }
    return completion.future;
  }

  static Future<AppOpenAd> _loadAppOpenAd(String adUnitId) {
    final completer = Completer<AppOpenAd>();
    AppOpenAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          if (!completer.isCompleted) completer.complete(ad);
        },
        onAdFailedToLoad: (error) {
          if (!completer.isCompleted) completer.completeError(error);
        },
      ),
    );
    return completer.future;
  }

  /// Loads and displays one interstitial. Returns false if it cannot be shown.
  static Future<bool> showInterstitialAd() async {
    final InterstitialAd ad;
    try {
      ad = await _loadInterstitialAd(interstitialAdUnitId);
    } catch (_) {
      return false;
    }

    final completion = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!completion.isCompleted) completion.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        if (!completion.isCompleted) completion.complete(false);
      },
    );

    try {
      await ad.show();
    } catch (_) {
      ad.dispose();
      if (!completion.isCompleted) completion.complete(false);
    }
    return completion.future;
  }

  static Future<InterstitialAd> _loadInterstitialAd(String adUnitId) {
    final completer = Completer<InterstitialAd>();
    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          if (!completer.isCompleted) completer.complete(ad);
        },
        onAdFailedToLoad: (error) {
          if (!completer.isCompleted) completer.completeError(error);
        },
      ),
    );
    return completer.future;
  }

  static String get interstitialAdUnitId => unitIdInterstitial;
  static String get appOpenAdUnitId => unitIdAppOpen;
}
