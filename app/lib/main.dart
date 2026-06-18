import 'package:flutter/material.dart';

import 'data/apk_data.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'services/app_manager.dart';
import 'services/launcher_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MasterLauncherApp());
}

class MasterLauncherApp extends StatelessWidget {
  const MasterLauncherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Master Launcher',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3D7BF7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const LauncherRoot(),
    );
  }
}

class LauncherRoot extends StatefulWidget {
  const LauncherRoot({super.key});

  @override
  State<LauncherRoot> createState() => _LauncherRootState();
}

class _LauncherRootState extends State<LauncherRoot>
    with WidgetsBindingObserver {
  final _appManager = AppManager();
  final _launcherService = LauncherService();
  bool _loading = true;
  bool _suppressAutoLaunch = false;
  String? _error;
  List<ManagedApp> _apps = [];
  String? _defaultAppId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _launcherService.listenForSecretSettings(_handleSecretSettingsRequest);
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_suppressAutoLaunch) {
      _maybeAutoLaunchDefault();
    }
  }

  Future<void> _bootstrap() async {
    try {
      if (bundledApps.isEmpty) {
        setState(() {
          _apps = [];
          _defaultAppId = null;
          _loading = false;
        });
        await _promptSecretKeyServiceIfNeeded();
        return;
      }

      final apps = await _appManager.prepareApps();
      final defaultId = await _appManager.getEffectiveDefaultAppId();
      final openSettings = await _launcherService.consumeOpenSettingsIntent();

      if (!mounted) return;
      setState(() {
        _apps = apps;
        _defaultAppId = defaultId;
        _loading = false;
      });

      await _promptSecretKeyServiceIfNeeded();

      if (openSettings) {
        await _openSettingsScreen();
      } else {
        await _maybeAutoLaunchDefault();
        await _promptDefaultLauncherIfNeeded();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _promptSecretKeyServiceIfNeeded() async {
    if (!mounted) return;
    final enabled = await _launcherService.isSecretKeyServiceEnabled();
    if (enabled || !mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Enable secret settings key'),
          content: const Text(
            'To open launcher settings while another app is running, '
            'enable "Master Launcher" under Accessibility.\n\n'
            'Then press Volume Down 5 times quickly from any app.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Later'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _launcherService.openSecretKeyServiceSettings();
              },
              child: const Text('Open accessibility'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _promptDefaultLauncherIfNeeded() async {
    final isDefault = await _launcherService.isDefaultLauncher();
    if (isDefault || !mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Set as default launcher'),
          content: const Text(
            'To auto-start after reboot and open apps from home, '
            'set Master Launcher as your default home app.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Later'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _launcherService.openHomeSettings();
              },
              child: const Text('Open settings'),
            ),
          ],
        );
      },
    );
  }

  void _handleSecretSettingsRequest() {
    _openSettingsScreen();
  }

  Future<void> _openSettingsScreen() async {
    if (!mounted) return;

    _suppressAutoLaunch = true;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SettingsScreen(
          apps: _apps,
          appManager: _appManager,
          launcherService: _launcherService,
          currentDefaultId: _defaultAppId,
        ),
      ),
    );

    final apps = await _refreshApps();
    if (!mounted) return;
    setState(() => _apps = apps);
    _suppressAutoLaunch = false;
  }

  Future<void> _maybeAutoLaunchDefault() async {
    if (_loading || _suppressAutoLaunch) return;

    final defaultId =
        _defaultAppId ?? await _appManager.getEffectiveDefaultAppId();
    if (defaultId == null) return;

    final app = _appManager.findById(_apps, defaultId);
    if (app == null || !app.isInstalled) return;

    await _appManager.launchManagedApp(app);
  }

  Future<List<ManagedApp>> _refreshApps() async {
    final apps = await _appManager.prepareApps();
    final defaultId = await _appManager.getEffectiveDefaultAppId();
    if (mounted) {
      setState(() {
        _apps = apps;
        _defaultAppId = defaultId;
      });
    }
    return apps;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Failed to load launcher:\n$_error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return HomeScreen(
      apps: _apps,
      appManager: _appManager,
      launcherService: _launcherService,
      currentDefaultId: _defaultAppId,
      onAppsChanged: _refreshApps,
      onOpenSettings: _openSettingsScreen,
    );
  }
}
