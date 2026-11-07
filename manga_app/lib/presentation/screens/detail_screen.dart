import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/chapter.dart';
import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../providers/data_providers.dart';
import '../providers/usecase_providers.dart';
import '../widgets/error_view.dart';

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
          message: 'Could not load manga.\n$err',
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
              child: Image.network(
                manga.coverUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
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

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({required this.manga, required this.chapter});

  final Manga manga;
  final Chapter chapter;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        child: Text(chapter.number, style: const TextStyle(fontSize: 12)),
      ),
      title: Text(chapter.title ?? 'Chapter ${chapter.number}'),
      subtitle: chapter.pageCount != null
          ? Text('${chapter.pageCount} pages')
          : null,
      trailing: IconButton(
        icon: const Icon(Icons.download_outlined),
        tooltip: 'Download (coming in Stage 7)',
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Download comes in Stage 7')),
          );
        },
      ),
      onTap: () => context.push(
        '/source/${manga.key.sourceId}/manga/${manga.key.mangaId}'
            '/chapter/${chapter.chapterId}',
      ),
    );
  }
}