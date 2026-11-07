import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';
import '../../domain/entities/download_record.dart';
import '../providers/data_providers.dart';
import '../providers/repository_providers.dart';
import '../widgets/error_view.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadsProvider);
    final used = ref.watch(storageUsedProvider);
    final cap = ref.watch(settingsProvider).storageCapBytes;

    return Scaffold(
      appBar: AppBar(title: const Text('Downloads')),
      body: Column(
        children: [
          _StorageBar(usedBytes: used, capBytes: cap),
          Expanded(
            child: downloads.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => ErrorView(
                message: 'Could not load downloads.\n$err',
                onRetry: () => ref.invalidate(downloadsProvider),
              ),
              data: (items) {
                if (items.isEmpty) return const _EmptyDownloads();
                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _DownloadTile(record: items[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StorageBar extends StatelessWidget {
  const _StorageBar({required this.usedBytes, required this.capBytes});

  final int usedBytes;
  final int capBytes;

  @override
  Widget build(BuildContext context) {
    final fraction = capBytes == 0 ? 0.0 : (usedBytes / capBytes).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${formatBytes(usedBytes)} of ${formatBytes(capBytes)}',
                style: const TextStyle(fontSize: 13),
              ),
              Text(
                '${(fraction * 100).toStringAsFixed(1)}%',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(value: fraction, minHeight: 6),
          ),
        ],
      ),
    );
  }
}

class _EmptyDownloads extends StatelessWidget {
  const _EmptyDownloads();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.download_outlined, size: 48, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'No downloads yet.\n'
                  'Tap the ⬇ icon on any chapter to save it for offline reading.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class _DownloadTile extends ConsumerWidget {
  const _DownloadTile({required this.record});

  final DownloadRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(child: Text(record.chapterNumber)),
        title: Text(
          record.mangaTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          'Ch. ${record.chapterNumber} · ${formatBytes(record.sizeBytes)}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Delete download',
          onPressed: () async {
            await ref
                .read(downloadRepositoryProvider)
                .delete(record.mangaKey, record.chapterId);
          },
        ),
      ),
    );
  }
}