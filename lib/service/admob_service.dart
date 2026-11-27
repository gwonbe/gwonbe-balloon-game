import 'dart:async';
import 'dart:io';

import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdmobService {
  static String? get interstitialAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/1033173712';
    }
    if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/4411468910';
    }
    return null;
  }

  /// Loads and displays one interstitial. Returns false if it cannot be shown.
  static Future<bool> showInterstitialAd() async {
    final adUnitId = interstitialAdUnitId;
    if (adUnitId == null) return false;

    final InterstitialAd ad;
    try {
      ad = await _loadInterstitialAd(adUnitId);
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
}
