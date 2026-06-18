import 'package:flutter/services.dart';

class LauncherService {
  static const _channel = MethodChannel('com.example.masterlauncher/launcher');
  static const _eventChannel =
      MethodChannel('com.example.masterlauncher/events');

  Future<String?> getPackageNameFromApk(String filePath) async {
    return _channel.invokeMethod<String>('getPackageNameFromApk', {
      'path': filePath,
    });
  }

  Future<bool> isPackageInstalled(String packageName) async {
    final result = await _channel.invokeMethod<bool>('isPackageInstalled', {
      'packageName': packageName,
    });
    return result ?? false;
  }

  Future<String?> installApk(String filePath) async {
    return _channel.invokeMethod<String>('installApk', {'path': filePath});
  }

  Future<bool> canRequestPackageInstalls() async {
    final result =
        await _channel.invokeMethod<bool>('canRequestPackageInstalls');
    return result ?? false;
  }

  Future<void> openInstallPermissionSettings() async {
    await _channel.invokeMethod<void>('openInstallPermissionSettings');
  }

  Future<bool> launchApp(String packageName) async {
    final result = await _channel.invokeMethod<bool>('launchApp', {
      'packageName': packageName,
    });
    return result ?? false;
  }

  Future<bool> isDefaultLauncher() async {
    final result = await _channel.invokeMethod<bool>('isDefaultLauncher');
    return result ?? false;
  }

  Future<void> openHomeSettings() async {
    await _channel.invokeMethod<void>('openHomeSettings');
  }

  Future<void> openAppSettings({String? packageName}) async {
    await _channel.invokeMethod<void>('openAppSettings', {
      'packageName': packageName,
    });
  }

  Future<String> getCacheDir() async {
    final result = await _channel.invokeMethod<String>('getCacheDir');
    if (result == null || result.isEmpty) {
      throw StateError('Native cache directory unavailable');
    }
    return result;
  }

  Future<String?> getPref(String key) async {
    return _channel.invokeMethod<String>('getPref', {'key': key});
  }

  Future<void> setPref(String key, String? value) async {
    await _channel.invokeMethod<void>('setPref', {
      'key': key,
      'value': value,
    });
  }

  Future<bool> isSecretKeyServiceEnabled() async {
    final result =
        await _channel.invokeMethod<bool>('isSecretKeyServiceEnabled');
    return result ?? false;
  }

  Future<void> openSecretKeyServiceSettings() async {
    await _channel.invokeMethod<void>('openSecretKeyServiceSettings');
  }

  Future<bool> consumeOpenSettingsIntent() async {
    final result =
        await _channel.invokeMethod<bool>('consumeOpenSettingsIntent');
    return result ?? false;
  }

  void listenForSecretSettings(VoidCallback onOpen) {
    _eventChannel.setMethodCallHandler((call) async {
      if (call.method == 'openSecretSettings') {
        onOpen();
      }
    });
  }
}
