import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/data_providers.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Appearance'),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Theme'),
            subtitle: Text(
              settings.isDark ? 'Dark' : 'Light',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                _showThemePicker(context, notifier, settings.themeMode),
          ),
          const Divider(),

          const _SectionHeader('Reading'),
          ListTile(
            leading: const Icon(Icons.high_quality_outlined),
            title: const Text('Image quality'),
            subtitle: Text(
              settings.quality == 'data'
                  ? 'Original (larger files)'
                  : 'Data saver (compressed)',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                _showQualityPicker(context, notifier, settings.quality),
          ),
          ListTile(
            leading: const Icon(Icons.source_outlined),
            title: const Text('Preferred source'),
            subtitle: Text(_sourceName(settings.preferredSourceId)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showSourcePicker(
              context,
              notifier,
              settings.preferredSourceId,
            ),
          ),
          const Divider(),
          const _SectionHeader('Content'),
          SwitchListTile(
            secondary: Icon(
              Icons.explicit_outlined,
              color: ref.watch(nsfwChipProvider) ? Colors.red.shade600 : null,
            ),
            title: const Text('Show NSFW content'),
            subtitle: const Text(
              'Include erotica and pornographic titles in search results. '
                  'Resets to off when the app closes.',
            ),
            isThreeLine: true,
            value: ref.watch(nsfwChipProvider),
            onChanged: (value) =>
                ref.read(nsfwChipProvider.notifier).set(value),
          ),
          const Divider(),

          const _SectionHeader('Storage'),
          ListTile(
            leading: const Icon(Icons.storage_outlined),
            title: const Text('Storage cap'),
            subtitle: Text(formatBytes(settings.storageCapBytes)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showStorageCapPicker(
              context,
              notifier,
              settings.storageCapBytes,
            ),
          ),
          const Divider(),

          const _SectionHeader('Content'),
          SwitchListTile(
            secondary: const Icon(Icons.explicit_outlined),
            title: const Text('Show adult content'),
            subtitle: const Text(
              'Include erotica and pornographic ratings. Off by default.',
            ),
            value: settings.showAdultContent,
            onChanged: (v) => notifier.setShowAdultContent(v),
          ),

          const Divider(),

          const _SectionHeader('About'),
          const ListTile(
            leading: Icon(Icons.source_outlined),
            title: Text('MangaDex'),
            subtitle: Text(
              'Manga data and images provided by MangaDex.\n'
              'This app is for personal use only — not for distribution.',
            ),
            isThreeLine: true,
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('App version'),
            subtitle: Text('Manga Shelf 1.0.0'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _showThemePicker(
    BuildContext context,
    SettingsNotifier notifier,
    String current,
  ) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => RadioGroup<String>(
        groupValue: current,
        onChanged: (value) => Navigator.pop(ctx, value),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Theme',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              RadioListTile<String>(
                title: Text('Dark'),
                subtitle: Text('Easy on the eyes — ideal for reading'),
                value: 'dark',
              ),
              RadioListTile<String>(
                title: Text('Light'),
                subtitle: Text('Bright and clean'),
                value: 'light',
              ),
              SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (result != null && result != current) {
      notifier.setThemeMode(result);
    }
  }

  Future<void> _showQualityPicker(
    BuildContext context,
    SettingsNotifier notifier,
    String current,
  ) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => RadioGroup<String>(
        groupValue: current,
        onChanged: (value) => Navigator.pop(ctx, value),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Image quality',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              RadioListTile<String>(
                title: Text('Data saver'),
                subtitle: Text('Compressed — smaller, faster'),
                value: 'data-saver',
              ),
              RadioListTile<String>(
                title: Text('Original'),
                subtitle: Text('Full quality — larger files'),
                value: 'data',
              ),
              SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (result != null && result != current) {
      notifier.setQuality(result);
    }
  }

  Future<void> _showStorageCapPicker(
    BuildContext context,
    SettingsNotifier notifier,
    int current,
  ) async {
    const gb = 1024 * 1024 * 1024;
    final options = <int>[1 * gb, 2 * gb, 5 * gb, 10 * gb];
    final result = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => RadioGroup<int>(
        groupValue: current,
        onChanged: (value) => Navigator.pop(ctx, value),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Storage cap',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              for (final opt in options)
                RadioListTile<int>(
                  title: Text(formatBytes(opt)),
                  value: opt,
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (result != null && result != current) {
      notifier.setStorageCap(result);
    }
  }

  String _sourceName(String id) {
    switch (id) {
      case 'mangadex':
        return 'MangaDex';
      default:
        return id;
    }
  }

  Future<void> _showSourcePicker(
    BuildContext context,
    SettingsNotifier notifier,
    String current,
  ) async {
    final sources = <({String id, String name, bool available})>[
      (id: 'mangadex', name: 'MangaDex', available: true),
      (id: 'comick', name: 'Comick (coming soon)', available: false),
      (id: 'mangaplus', name: 'Manga Plus (coming soon)', available: false),
    ];

    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Preferred source',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            for (final src in sources)
              ListTile(
                enabled: src.available,
                leading: Icon(
                  src.id == current
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: src.available ? null : Colors.grey,
                ),
                title: Text(
                  src.name,
                  style: TextStyle(
                    color: src.available ? null : Colors.grey,
                  ),
                ),
                subtitle: src.id == 'mangadex'
                    ? const Text('Only source available')
                    : null,
                onTap: src.available
                    ? () => Navigator.pop(ctx, src.id)
                    : null,
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (result != null && result != current) {
      notifier.setPreferredSource(result);
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Theme.of(context)
              .extension<dynamic>()
              ?.textTertiary as Color? ??
              Theme.of(context).colorScheme.onSurfaceVariant,
          letterSpacing: 1,
        ),
      ),
    );
  }
}