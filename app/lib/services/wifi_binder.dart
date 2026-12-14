import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class WifiBinder {
  static const MethodChannel _channel = MethodChannel('com.esp32.lfcontroller/wifi');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> bindToWifi() async {
    if (!_isAndroid) return false;
    try {
      final bound = await _channel.invokeMethod<bool>('bindToWifi');
      return bound ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> unbindWifi() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('unbindWifi');
    } catch (_) {
    }
  }
}
