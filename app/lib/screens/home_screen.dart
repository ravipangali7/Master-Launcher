import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/app_manager.dart';
import '../services/launcher_service.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.apps,
    required this.appManager,
    required this.launcherService,
    required this.currentDefaultId,
    required this.onAppsChanged,
    required this.onOpenSettings,
  });

  final List<ManagedApp> apps;
  final AppManager appManager;
  final LauncherService launcherService;
  final String? currentDefaultId;
  final Future<List<ManagedApp>> Function() onAppsChanged;
  final Future<void> Function() onOpenSettings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _secretTapCount = 5;
  static const _secretTapWindow = Duration(seconds: 2);

  int _cornerTapCount = 0;
  DateTime? _firstCornerTap;
  List<ManagedApp> _apps = [];

  @override
  void initState() {
    super.initState();
    _apps = widget.apps;
  }

  void _registerCornerTap() {
    final now = DateTime.now();
    if (_firstCornerTap == null ||
        now.difference(_firstCornerTap!) > _secretTapWindow) {
      _firstCornerTap = now;
      _cornerTapCount = 1;
      return;
    }

    _cornerTapCount += 1;
    if (_cornerTapCount >= _secretTapCount) {
      _cornerTapCount = 0;
      _firstCornerTap = null;
      _openSettings();
    }
  }

  Future<void> _openSettings() async {
    await widget.onOpenSettings();
    final refreshed = await widget.onAppsChanged();
    if (!mounted) return;
    setState(() => _apps = refreshed);
  }

  Future<void> _handleAppTap(ManagedApp app) async {
    if (app.isInstalled) {
      final launched = await widget.appManager.launchManagedApp(app);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open ${app.entry.name}')),
        );
      }
      return;
    }

    await widget.appManager.requestInstall(app);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Install ${app.entry.name}, then open it again'),
      ),
    );

    final refreshed = await widget.onAppsChanged();
    if (!mounted) return;
    setState(() => _apps = refreshed);
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.audioVolumeDown):
            _registerCornerTap,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: const Color(0xFF101418),
          body: SafeArea(
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                      child: Text(
                        'Master Launcher',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    Expanded(
                      child: _apps.isEmpty
                          ? const _EmptyAppsView()
                          : _AppsGrid(
                              apps: _apps,
                              onAppTap: _handleAppTap,
                            ),
                    ),
                  ],
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  width: 72,
                  height: 72,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: _registerCornerTap,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyAppsView extends StatelessWidget {
  const _EmptyAppsView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'No apps configured.\n'
          'Add APK entries in lib/data/apk_data.dart',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: Colors.white70),
        ),
      ),
    );
  }
}

class _AppsGrid extends StatelessWidget {
  const _AppsGrid({
    required this.apps,
    required this.onAppTap,
  });

  final List<ManagedApp> apps;
  final Future<void> Function(ManagedApp app) onAppTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 20,
        crossAxisSpacing: 20,
        childAspectRatio: 0.82,
      ),
      itemCount: apps.length,
      itemBuilder: (context, index) {
        final app = apps[index];
        return _AppTile(app: app, onTap: () => onAppTap(app));
      },
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.app,
    required this.onTap,
  });

  final ManagedApp app;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF1C2430),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: app.isInstalled
                      ? Colors.white12
                      : Colors.orange.withValues(alpha: 0.5),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Image.asset(
                  app.entry.imagePath,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.android,
                      size: 42,
                      color: Colors.white54,
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            app.entry.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          if (!app.isInstalled)
            const Text(
              'Tap to install',
              style: TextStyle(color: Colors.orangeAccent, fontSize: 11),
            ),
        ],
      ),
    );
  }
}
