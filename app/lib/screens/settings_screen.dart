import 'package:flutter/material.dart';

import '../services/app_manager.dart';
import '../services/launcher_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.apps,
    required this.appManager,
    required this.launcherService,
    required this.currentDefaultId,
  });

  final List<ManagedApp> apps;
  final AppManager appManager;
  final LauncherService launcherService;
  final String? currentDefaultId;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String? _selectedDefaultId;
  bool _isDefaultLauncher = false;
  bool _isSecretKeyServiceEnabled = false;

  @override
  void initState() {
    super.initState();
    _selectedDefaultId = widget.currentDefaultId;
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final isDefault = await widget.launcherService.isDefaultLauncher();
    final secretKeyEnabled =
        await widget.launcherService.isSecretKeyServiceEnabled();
    if (!mounted) return;
    setState(() {
      _isDefaultLauncher = isDefault;
      _isSecretKeyServiceEnabled = secretKeyEnabled;
    });
  }

  Future<void> _saveDefault(String? id) async {
    await widget.appManager.setRuntimeDefaultAppId(id);
    if (!mounted) return;
    setState(() => _selectedDefaultId = id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Default app updated')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Launcher Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Launcher status',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isDefaultLauncher
                        ? 'This app is the default home launcher.'
                        : 'This app is NOT the default home launcher.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: widget.launcherService.openHomeSettings,
                    child: const Text('Change default launcher'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Secret settings key',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isSecretKeyServiceEnabled
                        ? 'Volume Down x5 works from any app.'
                        : 'Enable accessibility so Volume Down x5 works '
                            'while another app is open.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: () async {
                      await widget.launcherService
                          .openSecretKeyServiceSettings();
                      await _loadStatus();
                    },
                    child: const Text('Open accessibility settings'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Auto-open app',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          _DefaultOptionTile(
            title: 'Show home screen (no auto-open)',
            selected: _selectedDefaultId == null,
            onTap: () => _saveDefault(null),
          ),
          for (final app in widget.apps)
            _DefaultOptionTile(
              title: app.entry.name,
              subtitle: app.isInstalled
                  ? (app.packageName ?? 'Installed')
                  : 'Not installed yet',
              selected: _selectedDefaultId == app.entry.id,
              enabled: app.isInstalled,
              onTap: () => _saveDefault(app.entry.id),
            ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Uninstall launcher',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Opens Android app info so you can uninstall Master Launcher '
                    'or clear its defaults.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                      foregroundColor: Theme.of(context).colorScheme.onError,
                    ),
                    onPressed: () => widget.launcherService.openAppSettings(),
                    child: const Text('Open launcher app info'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DefaultOptionTile extends StatelessWidget {
  const _DefaultOptionTile({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: enabled,
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).disabledColor,
      ),
      onTap: enabled ? onTap : null,
    );
  }
}
