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
          const _SectionHeader('Reading'),
          ListTile(
            title: const Text('Image quality'),
            subtitle: Text(
              settings.quality == 'data'
                  ? 'Original (larger files)'
                  : 'Data saver (compressed)',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showQualityPicker(context, notifier, settings.quality),
          ),
          ListTile(
            title: const Text('Preferred source'),
            subtitle: Text(
              _sourceName(settings.preferredSourceId),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showSourcePicker(
              context,
              notifier,
              settings.preferredSourceId,
            ),
          ),
          const Divider(),

          const _SectionHeader('Storage'),
          ListTile(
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
            subtitle: Text('0.1.0 (Stage 2 — UI on fakes)'),
          ),
        ],
      ),
    );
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
    // Only sources with a deployed adapter are selectable. More will be
    // added as the adapter registry grows — the list updates when a new
    // adapter is registered, no change needed here.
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
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}