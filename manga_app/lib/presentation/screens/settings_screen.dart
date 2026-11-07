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