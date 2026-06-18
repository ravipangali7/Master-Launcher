import 'dart:io';

import 'package:flutter/services.dart';

import '../data/apk_data.dart';
import '../models/app_entry.dart';
import 'launcher_service.dart';

class ManagedApp {
  const ManagedApp({
    required this.entry,
    required this.packageName,
    required this.isInstalled,
    required this.localApkPath,
  });

  final AppEntry entry;
  final String? packageName;
  final bool isInstalled;
  final String localApkPath;
}

class AppManager {
  AppManager({
    LauncherService? launcherService,
  }) : _launcher = launcherService ?? LauncherService();

  static const _packagePrefix = 'pkg_';
  static const _defaultAppKey = 'runtime_default_app_id';

  final LauncherService _launcher;

  Future<List<ManagedApp>> prepareApps() async {
    final apps = <ManagedApp>[];
    for (final entry in bundledApps) {
      apps.add(await _prepareEntry(entry));
    }
    return apps;
  }

  Future<ManagedApp> _prepareEntry(AppEntry entry) async {
    final localApkPath = await _copyApkToCache(entry.apkAssetPath, entry.id);
    var packageName = await _readStoredPackageName(entry.id);

    packageName ??= await _launcher.getPackageNameFromApk(localApkPath);
    if (packageName != null) {
      await _storePackageName(entry.id, packageName);
    }

    final installed = packageName != null &&
        await _launcher.isPackageInstalled(packageName);

    return ManagedApp(
      entry: entry,
      packageName: packageName,
      isInstalled: installed,
      localApkPath: localApkPath,
    );
  }

  Future<String> _copyApkToCache(String assetPath, String id) async {
    final cacheDir = await _launcher.getCacheDir();
    final file = File('$cacheDir/$id.apk');

    if (!await file.exists()) {
      final bytes = await rootBundle.load(assetPath);
      await file.writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        flush: true,
      );
    }

    return file.path;
  }

  Future<String?> _readStoredPackageName(String id) async {
    return _launcher.getPref('$_packagePrefix$id');
  }

  Future<void> _storePackageName(String id, String packageName) async {
    await _launcher.setPref('$_packagePrefix$id', packageName);
  }

  Future<String?> getEffectiveDefaultAppId() async {
    final runtimeDefault = await _launcher.getPref(_defaultAppKey);
    if (runtimeDefault != null) {
      return runtimeDefault.isEmpty ? null : runtimeDefault;
    }

    final defaults =
        bundledApps.where((entry) => entry.defaultApp).toList(growable: false);
    if (defaults.length == 1) {
      return defaults.first.id;
    }
    return null;
  }

  Future<void> setRuntimeDefaultAppId(String? id) async {
    await _launcher.setPref(_defaultAppKey, id ?? '');
  }

  Future<void> clearRuntimeDefault() async {
    await setRuntimeDefaultAppId(null);
  }

  Future<bool> ensureInstallPermission() async {
    if (await _launcher.canRequestPackageInstalls()) {
      return true;
    }
    await _launcher.openInstallPermissionSettings();
    return false;
  }

  Future<void> requestInstall(ManagedApp app) async {
    if (!await ensureInstallPermission()) {
      return;
    }
    final packageName = await _launcher.installApk(app.localApkPath);
    if (packageName != null) {
      await _storePackageName(app.entry.id, packageName);
    }
  }

  Future<bool> launchManagedApp(ManagedApp app) async {
    final packageName = app.packageName;
    if (packageName == null || !app.isInstalled) {
      return false;
    }
    return _launcher.launchApp(packageName);
  }

  ManagedApp? findById(List<ManagedApp> apps, String id) {
    for (final app in apps) {
      if (app.entry.id == id) {
        return app;
      }
    }
    return null;
  }
}
