import 'dart:io' show Platform, exit;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _platformChannel = MethodChannel('com.example.iptv/platform');

void registerPipModeListener(ValueChanged<bool>? onChanged) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  if (onChanged == null) {
    _platformChannel.setMethodCallHandler(null);
    return;
  }
  _platformChannel.setMethodCallHandler((call) async {
    if (call.method == 'pipModeChanged' && call.arguments is bool) {
      onChanged(call.arguments as bool);
    }
  });
}

Future<bool> enterAndroidPipMode() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    final result = await _platformChannel.invokeMethod<bool>('enterPip');
    return result ?? false;
  } catch (_) {
    return false;
  }
}

Future<String?> getPrimaryAndroidAbi() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
  try {
    return await _platformChannel.invokeMethod<String>('getPrimaryAbi');
  } catch (_) {
    return null;
  }
}

Future<String> installAndroidApk(String filePath) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return 'unsupported';
  }
  try {
    final result = await _platformChannel.invokeMethod<String>(
      'installApk',
      <String, Object?>{'path': filePath},
    );
    return result ?? 'error';
  } catch (_) {
    return 'error';
  }
}

Future<void> setNativeScreenBrightness(double? value) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await _platformChannel.invokeMethod<void>(
      'setBrightness',
      <String, Object?>{'value': value ?? -1.0},
    );
  } catch (_) {}
}

void exitApplication() {
  if (kIsWeb) return;
  if (Platform.isAndroid || Platform.isIOS) {
    SystemNavigator.pop();
  } else {
    exit(0);
  }
}
