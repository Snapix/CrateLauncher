import 'dart:async';
import 'package:flutter/services.dart';

import '../models/launcher_models.dart';

/// Clean Dart interface to CrateLauncher's native Android TV MethodChannel bridge.
/// Gracefully handles desktop/test environments where the native channel is absent.
class PlatformBridge {
  PlatformBridge._();

  static const MethodChannel _method = MethodChannel('com.crate.snap/launcher');
  static const EventChannel _events = EventChannel('com.crate.snap/events');

  static Stream<String> get eventStream {
    try {
      return _events
          .receiveBroadcastStream()
          .where((e) => e is String)
          .cast<String>();
    } catch (_) {
      return const Stream<String>.empty();
    }
  }

  static Future<List<InstalledApp>> getInstalledApps() async {
    try {
      final raw = await _method.invokeMethod<List<Object?>>('getInstalledApps');
      if (raw == null) return [];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(InstalledApp.fromMap)
          .where((a) => a.packageName.isNotEmpty)
          .toList();
    } on MissingPluginException {
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<Uint8List?> getAppIcon(String packageName) async {
    try {
      return await _method.invokeMethod<Uint8List>('getAppIcon', {
        'packageName': packageName,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List?> getAppBanner(String packageName) async {
    try {
      return await _method.invokeMethod<Uint8List>('getAppBanner', {
        'packageName': packageName,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<bool> launchApp(String packageName) async {
    try {
      return await _method.invokeMethod<bool>('launchApp', {
            'packageName': packageName,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> launchUrl(String url) async {
    try {
      return await _method.invokeMethod<bool>('launchUrl', {'url': url}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openAppInfo(String packageName) async {
    try {
      return await _method.invokeMethod<bool>('openAppInfo', {
            'packageName': packageName,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> uninstallApp(String packageName) async {
    try {
      return await _method.invokeMethod<bool>('uninstallApp', {
            'packageName': packageName,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isDefaultLauncher() async {
    try {
      return await _method.invokeMethod<bool>('isDefaultLauncher') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String> requestDefaultLauncher() async {
    try {
      return await _method.invokeMethod<String>('requestDefaultLauncher') ??
          'unavailable';
    } catch (_) {
      return 'unavailable';
    }
  }

  static Future<Map<String, String>> getAdbCommands() async {
    const fallback = <String, String>{
      'setDefault':
          'adb shell cmd package set-home-activity com.crate.snap/.MainActivity',
      'verify':
          'adb shell cmd package resolve-activity --brief -c android.intent.category.HOME',
      'disableGoogleTv':
          'adb shell pm disable-user --user 0 com.google.android.apps.tv.launcherx',
      'disableAndroidTv':
          'adb shell pm disable-user --user 0 com.google.android.tvlauncher',
      'restoreGoogleTv':
          'adb shell pm enable --user 0 com.google.android.apps.tv.launcherx',
      'restoreAndroidTv':
          'adb shell pm enable --user 0 com.google.android.tvlauncher',
      'install': 'adb install -r CrateLauncher.apk',
    };
    try {
      final raw = await _method.invokeMethod<Map<Object?, Object?>>(
        'getAdbCommands',
      );
      if (raw == null) return fallback;
      return raw.map((k, v) => MapEntry(k.toString(), v.toString()));
    } catch (_) {
      return fallback;
    }
  }

  static Future<bool> openSystemSettings(String section) async {
    try {
      return await _method.invokeMethod<bool>('openSystemSettings', {
            'section': section,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openInputSource() async {
    try {
      return await _method.invokeMethod<bool>('openInputSource') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openPowerMenu() async {
    try {
      return await _method.invokeMethod<bool>('openPowerMenu') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<SystemStatus> getSystemStatus() async {
    try {
      final raw = await _method.invokeMethod<Map<Object?, Object?>>(
        'getSystemStatus',
      );
      if (raw == null) return const SystemStatus();
      return SystemStatus.fromMap(raw);
    } catch (_) {
      return const SystemStatus();
    }
  }

  static Future<bool> sendMediaKey(String action) async {
    try {
      return await _method.invokeMethod<bool>('sendMediaKey', {
            'action': action,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> triggerVoiceSearch() async {
    try {
      return await _method.invokeMethod<bool>('triggerVoiceSearch') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> pickMediaFile({
    String mimeType = 'image/*',
    String prefix = 'wallpaper',
  }) async {
    try {
      return await _method.invokeMethod<String>('pickMediaFile', {
        'mimeType': mimeType,
        'prefix': prefix,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<bool> installLocalApk() async {
    try {
      return await _method.invokeMethod<bool>('installLocalApk') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> loadStateJson() async {
    try {
      return await _method.invokeMethod<String>('loadStateJson');
    } catch (_) {
      return null;
    }
  }

  static Future<bool> saveStateJson(String content) async {
    try {
      return await _method.invokeMethod<bool>('saveStateJson', {
            'content': content,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> exportJsonFile(String fileName, String content) async {
    try {
      return await _method.invokeMethod<bool>('exportJsonFile', {
            'fileName': fileName,
            'content': content,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> importJsonFile() async {
    try {
      return await _method.invokeMethod<String>('importJsonFile');
    } catch (_) {
      return null;
    }
  }

  static Future<void> setImmersiveMode() async {
    try {
      await _method.invokeMethod<bool>('setImmersiveMode');
    } catch (_) {}
  }
}
