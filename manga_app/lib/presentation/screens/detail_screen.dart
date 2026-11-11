import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/chapter.dart';
import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../providers/data_providers.dart';
import '../providers/usecase_providers.dart';
import '../widgets/error_view.dart';
import '../../domain/entities/download_record.dart';
import 'package:cached_network_image/cached_network_image.dart';

class DetailScreen extends ConsumerWidget {
  const DetailScreen({
    super.key,
    required this.sourceId,
    required this.mangaId,
  });

  final String sourceId;
  final String mangaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = MangaKey(sourceId: sourceId, mangaId: mangaId);
    final detail = ref.watch(mangaDetailProvider(key));

    return Scaffold(
      appBar: AppBar(
        title: Text(detail.value?.manga.title ?? 'Detail'),
        actions: [
          if (detail.value != null)
            _FavoriteButton(manga: detail.value!.manga),
        ],
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ErrorView(
          error: err,
          onRetry: () => ref.invalidate(mangaDetailProvider(key)),
        ),
        data: (data) => _DetailBody(
          manga: data.manga,
          chapters: data.chapters,
        ),
      ),
    );
  }
}

class _FavoriteButton extends ConsumerWidget {
  const _FavoriteButton({required this.manga});

  final Manga manga;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(isFavoriteProvider(manga.key));
    return IconButton(
      tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
      icon: Icon(isFav ? Icons.star : Icons.star_border),
      onPressed: () async {
        try {
          await ref.read(toggleFavoriteProvider).execute(manga);
        } catch (e) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update favorite: $e')),
          );
        }
      },
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.manga, required this.chapters});

  final Manga manga;
  final List<Chapter> chapters;

  bool get _mostlySinglePage {
    if (chapters.isEmpty) return false;
    final single = chapters.where((c) => (c.pageCount ?? 0) <= 1).length;
    return single > chapters.length / 2;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        _Header(manga: manga),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            '${chapters.length} ${chapters.length == 1 ? "chapter" : "chapters"}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (_mostlySinglePage)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              border: Border.all(color: Colors.amber.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber,
                    color: Colors.amber.shade800, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'This series appears to be taken down — many chapters '
                        'contain only a placeholder notice page. Reading may not work.',
                    style:
                    TextStyle(fontSize: 12, color: Colors.amber.shade900),
                  ),
                ),
              ],
            ),
          ),
        if (chapters.isEmpty)
          const _NoChaptersNotice()
        else
          ...chapters.map((c) => _ChapterTile(manga: manga, chapter: c)),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _NoChaptersNotice extends StatelessWidget {
  const _NoChaptersNotice();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.info_outline, size: 40, color: Colors.grey.shade600),
          const SizedBox(height: 12),
          Text(
            'No readable chapters on MangaDex',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "This title's chapters are only available as external links to the "
                "publisher's site, or they were removed after a takedown request. "
                "Try another manga — or add a second source later.",
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.manga});

  final Manga manga;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 110,
              height: 165,
              child: CachedNetworkImage(
                imageUrl: manga.coverUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: Colors.grey.shade200,
                  child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey.shade300,
                  child: const Icon(Icons.image_not_supported_outlined),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(manga.title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                if (manga.author != null)
                  Text(
                    manga.author!,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                if (manga.status != null) ...[
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(manga.status!),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
                if (manga.description != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    manga.description!,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChapterTile extends ConsumerWidget {
  const _ChapterTile({required this.manga, required this.chapter});

  final Manga manga;
  final Chapter chapter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Look up this chapter's download status (if any).
    DownloadRecord? record;
    final downloads = ref.watch(downloadsProvider).value;
    if (downloads != null) {
      for (final r in downloads) {
        if (r.mangaKey == manga.key && r.chapterId == chapter.chapterId) {
          record = r;
          break;
        }
      }
    }
    return ListTile(
      leading: CircleAvatar(
        child: Text(chapter.number, style: const TextStyle(fontSize: 12)),
      ),
      title: Text(chapter.title ?? 'Chapter ${chapter.number}'),
      subtitle: chapter.pageCount != null
          ? Text('${chapter.pageCount} pages')
          : null,
      trailing: _DownloadButton(
        manga: manga,
        chapter: chapter,
        record: record,
      ),
      onTap: () => context.push(
        '/source/${manga.key.sourceId}/manga/${manga.key.mangaId}'
            '/chapter/${chapter.chapterId}',
      ),
    );
  }
}

class _DownloadButton extends ConsumerWidget {
  const _DownloadButton({
    required this.manga,
    required this.chapter,
    required this.record,
  });

  final Manga manga;
  final Chapter chapter;
  final DownloadRecord? record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = record?.status;

    if (status == DownloadStatus.done) {
      return IconButton(
        icon: const Icon(Icons.download_done),
        color: Colors.green.shade700,
        tooltip: 'Downloaded',
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Already downloaded')),
          );
        },
      );
    }

    if (status == DownloadStatus.downloading ||
        status == DownloadStatus.queued) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            value: status == DownloadStatus.queued
                ? null
                : (record!.pageCount == 0
                ? null
                : record!.pagesDone / record!.pageCount),
          ),
        ),
      );
    }

    // Not downloaded, or paused/failed → allow download/resume.
    return IconButton(
      icon: Icon(
        status == DownloadStatus.paused || status == DownloadStatus.failed
            ? Icons.refresh
            : Icons.download_outlined,
      ),
      tooltip: status == DownloadStatus.paused || status == DownloadStatus.failed
          ? 'Resume download'
          : 'Download chapter',
      onPressed: () async {
        try {
          await ref.read(queueDownloadProvider).execute(
            manga: manga,
            chapter: chapter,
            quality: ref.read(qualityProvider),
          );
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Queued: Ch. ${chapter.number}'),
              duration: const Duration(seconds: 2),
            ),
          );
        } catch (e) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Download failed: $e')),
          );
        }
      },
    );
  }
}