import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class VibrationFeedback {
  VibrationFeedback._();

  static Future<void> vibrate({int durationMs = 300}) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await const MethodChannel('pangteojyo/haptics').invokeMethod<void>(
          'vibrate',
          {'durationMs': durationMs},
        );
        return;
      } on PlatformException {
        // Native 진동을 사용할 수 없는 기기에서는 Flutter 햅틱으로 대체한다.
      } on MissingPluginException {
        // Native 진동 채널이 없는 빌드에서는 Flutter 햅틱으로 대체한다.
      }
    }
    await HapticFeedback.heavyImpact();
  }
}
