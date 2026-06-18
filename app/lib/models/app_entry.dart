class AppEntry {
  const AppEntry({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.apkAssetPath,
    this.defaultApp = false,
  });

  final String id;
  final String name;
  final String imagePath;
  final String apkAssetPath;
  final bool defaultApp;

  AppEntry copyWith({
    String? id,
    String? name,
    String? imagePath,
    String? apkAssetPath,
    bool? defaultApp,
  }) {
    return AppEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      imagePath: imagePath ?? this.imagePath,
      apkAssetPath: apkAssetPath ?? this.apkAssetPath,
      defaultApp: defaultApp ?? this.defaultApp,
    );
  }
}
