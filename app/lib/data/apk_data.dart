import '../models/app_entry.dart';

/// Edit this list to add bundled APKs.
///
/// - Put APK files in `assets/apks/`
/// - Put icons in `assets/images/`
/// - Set exactly one `defaultApp: true` to auto-open on launcher start/reboot.
/// - If all are `false`, the launcher home screen shows every bundled app.
const List<AppEntry> bundledApps = [
  // Example (replace with your real APK and image):
  AppEntry(
    id: 'lunatv',
    name: 'Luna Tv',
    imagePath: 'assets/images/logo.png',
    apkAssetPath: 'assets/apks/lunatv.apk',
    defaultApp: true,
  ),
];
