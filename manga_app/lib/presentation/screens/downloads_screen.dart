import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/download_record.dart';
import '../providers/data_providers.dart';
import '../providers/repository_providers.dart';
import '../providers/settings_provider.dart';
import '../providers/usecase_providers.dart';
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
                error: err,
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
    final fraction =
    capBytes == 0 ? 0.0 : (usedBytes / capBytes).clamp(0.0, 1.0);
    final isWarning = fraction >= 0.9;
    final isCritical = fraction >= 0.95;

    final color = isCritical
        ? Colors.red.shade600
        : isWarning
        ? Colors.amber.shade700
        : null;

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
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isWarning ? FontWeight.w600 : FontWeight.normal,
                  color: color ?? Colors.grey.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              color: color,
            ),
          ),
          if (isWarning) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  isCritical ? Icons.error : Icons.warning_amber,
                  size: 14,
                  color: color,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    isCritical
                        ? 'Storage is nearly full. Delete downloads or increase the cap.'
                        : 'Storage getting full. Consider increasing the cap.',
                    style: TextStyle(fontSize: 12, color: color),
                  ),
                ),
              ],
            ),
          ],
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
    final isActive = record.status == DownloadStatus.downloading ||
        record.status == DownloadStatus.queued;
    final isDone = record.status == DownloadStatus.done;
    final fraction = record.pageCount == 0
        ? 0.0
        : (record.pagesDone / record.pageCount).clamp(0.0, 1.0);

    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            leading: _StatusIcon(status: record.status, fraction: fraction),
            title: Text(
              record.mangaTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: _buildSubtitle(record, fraction),
            trailing: _buildActions(context, ref, record),
            onTap: isDone
                ? () => context.push(
              '/source/${record.mangaKey.sourceId}/manga/'
                  '${record.mangaKey.mangaId}/chapter/${record.chapterId}',
            )
                : null,
          ),
          if (isActive)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(value: fraction, minHeight: 3),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubtitle(DownloadRecord record, double fraction) {
    switch (record.status) {
      case DownloadStatus.queued:
        return Text('Queued · Ch. ${record.chapterNumber}');
      case DownloadStatus.downloading:
        return Text(
          'Ch. ${record.chapterNumber} · '
              '${record.pagesDone}/${record.pageCount} pages · '
              '${formatBytes(record.sizeBytes)}',
        );
      case DownloadStatus.paused:
        return Text(
          'Paused · Ch. ${record.chapterNumber} · '
              '${record.pagesDone}/${record.pageCount} pages',
        );
      case DownloadStatus.failed:
        return Text(
          'Failed · Ch. ${record.chapterNumber}${record.error != null ? " · ${record.error}" : ""}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        );
      case DownloadStatus.done:
        return Text(
          'Ch. ${record.chapterNumber} · ${formatBytes(record.sizeBytes)}',
        );
    }
  }

  Widget _buildActions(
      BuildContext context,
      WidgetRef ref,
      DownloadRecord record,
      ) {
    switch (record.status) {
      case DownloadStatus.downloading:
      case DownloadStatus.queued:
        return IconButton(
          icon: const Icon(Icons.pause_circle_outline),
          tooltip: 'Cancel download',
          onPressed: () => ref
              .read(downloadRepositoryProvider)
              .cancel(record.mangaKey, record.chapterId),
        );

      case DownloadStatus.paused:
      case DownloadStatus.failed:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.play_circle_outline),
              tooltip: 'Resume',
              onPressed: () => ref
                  .read(queueDownloadProvider)
                  .resume(
                mangaKey: record.mangaKey,
                chapterId: record.chapterId,
                quality: ref.read(qualityProvider),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
              onPressed: () => ref
                  .read(downloadRepositoryProvider)
                  .delete(record.mangaKey, record.chapterId),
            ),
          ],
        );
      case DownloadStatus.done:
        return IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Delete',
          onPressed: () => ref
              .read(downloadRepositoryProvider)
              .delete(record.mangaKey, record.chapterId),
        );
    }
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.status, required this.fraction});

  final DownloadStatus status;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case DownloadStatus.queued:
        return const CircleAvatar(
          backgroundColor: Color(0xFFE0E0E0),
          child: Icon(Icons.schedule, size: 20, color: Colors.black54),
        );
      case DownloadStatus.downloading:
        return SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(value: fraction, strokeWidth: 3),
              Text(
                '${(fraction * 100).round()}',
                style: const TextStyle(fontSize: 10),
              ),
            ],
          ),
        );
      case DownloadStatus.paused:
        return const CircleAvatar(
          backgroundColor: Color(0xFFFFF3CD),
          child: Icon(Icons.pause, size: 20, color: Colors.black54),
        );
      case DownloadStatus.failed:
        return const CircleAvatar(
          backgroundColor: Color(0xFFF8D7DA),
          child: Icon(Icons.error_outline, size: 20, color: Colors.black54),
        );
      case DownloadStatus.done:
        return const CircleAvatar(
          backgroundColor: Color(0xFFD4EDDA),
          child: Icon(Icons.check, size: 20, color: Colors.black54),
        );
    }
  }
}