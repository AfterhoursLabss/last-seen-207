import 'package:flutter/services.dart';

/// Small things that only the phone itself can do. See `MainActivity.kt`.
abstract final class Phone {
  static const MethodChannel _channel = MethodChannel(
    'space.afterhourslabs.lastseen207/phone',
  );

  /// Keeps the screen from going dark, for example during a call.
  static Future<void> keepAwake({required bool isOn}) async {
    try {
      await _channel.invokeMethod<void>('keepAwake', isOn);
    } on MissingPluginException {
      // In a test there is no phone.
    }
  }
}
