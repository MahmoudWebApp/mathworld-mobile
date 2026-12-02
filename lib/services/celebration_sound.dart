import 'package:flutter/services.dart';

class CelebrationSound {
  const CelebrationSound._();
  static const _channel = MethodChannel('mathsuper/celebration');

  /// Optional native feedback, independent of sound and never blocking success.
  static Future<void> haptic({required bool enabled, bool premium = false}) async {
    if (!enabled) return;
    try {
      if (premium) {
        await HapticFeedback.mediumImpact();
      } else {
        await HapticFeedback.lightImpact();
      }
    } on MissingPluginException {
      // No haptics on unsupported platforms.
    } on PlatformException {
      // Feedback is optional.
    }
  }

  static Future<void> play({required bool enabled, bool premium = false}) async {
    if (!enabled) return;
    try {
      await _channel.invokeMethod<void>('play', {'premium': premium});
    } on MissingPluginException {
      // Other platforms remain silent until their native implementation exists.
    } on PlatformException {
      // Feedback must never interrupt a confirmed answer or subscription.
    }
  }
}
