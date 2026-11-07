import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/chapter.dart';
import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/page_ref.dart';
import '../../domain/entities/reading_progress.dart';
import '../providers/data_providers.dart';
import '../providers/usecase_providers.dart';
import 'dart:io';
import '../../domain/entities/app_failure.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.sourceId,
    required this.mangaId,
    required this.chapterId,
  });

  final String sourceId;
  final String mangaId;
  final String chapterId;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  final _pageController = PageController();
  int _currentPage = 0;
  bool _chromeVisible = true;

  // Debounce timer — design specifies ~1s to avoid a Hive write per page turn.
  Timer? _saveDebounce;

  /// Quality captured on first open — mid-chapter quality flips would
  /// force a re-fetch that interrupts reading. New chapters get new quality.
  late final String _quality;
  // Cached from build() so _flushProgress() (called from dispose) can use
  // them without `ref.read` on .autoDispose providers during teardown.
  List<PageRef>? _cachedPages;
  ({Manga manga, List<Chapter> chapters})? _cachedDetail;

  MangaKey get _mangaKey =>
      MangaKey(sourceId: widget.sourceId, mangaId: widget.mangaId);

  @override
  void initState() {
    super.initState();
    _quality = ref.read(qualityProvider);
  }
  @override
  void dispose() {
    _saveDebounce?.cancel();
    _flushProgress();
    _pageController.dispose();
    super.dispose();
  }

  void _flushProgress() {
    final pages = _cachedPages;
    final detail = _cachedDetail;
    if (pages == null || pages.isEmpty || detail == null) return;

    Chapter? chapter;
    for (final c in detail.chapters) {
      if (c.chapterId == widget.chapterId) {
        chapter = c;
        break;
      }
    }
    if (chapter == null) return;

    final progress = ReadingProgress(
      mangaKey: _mangaKey,
      chapterId: widget.chapterId,
      chapterNumber: chapter.number,
      chapterTitle: chapter.title,
      pageIndex: _currentPage,
      pageCount: pages.length,
      mangaTitle: detail.manga.title,
      coverUrl: detail.manga.coverUrl,
      updatedAt: DateTime.now(),
    );

    ref.read(saveProgressProvider).execute(progress).catchError((Object e) {
      debugPrint('Failed to save reading progress: $e');
    });
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(seconds: 1), _flushProgress);
  }

  void _toggleChrome() {
    setState(() => _chromeVisible = !_chromeVisible);
  }

  @override
  Widget build(BuildContext context) {
    final args = (
    mangaKey: _mangaKey,
    chapterId: widget.chapterId,
    quality: _quality,
    );
    final pagesAsync = ref.watch(chapterPagesProvider(args));
    final detailAsync = ref.watch(mangaDetailProvider(_mangaKey));

    // Cache for dispose() — see _flushProgress().
    _cachedPages = pagesAsync.value;
    _cachedDetail = detailAsync.value;

    return Scaffold(
      backgroundColor: Colors.black,
      body: pagesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => err is OfflineFailure
            ? _ReaderOfflineNotice(
          onRetry: () => ref.invalidate(chapterPagesProvider(args)),
        )
            : _ReaderError(
          error: err,
          onRetry: () => ref.invalidate(chapterPagesProvider(args)),
        ),
        data: (pages) {
          if (pages.isEmpty) {
            return const Center(
              child: Text(
                'No pages in this chapter.',
                style: TextStyle(color: Colors.white),
              ),
            );
          }
          return Stack(
            children: [
              GestureDetector(
                onTap: _toggleChrome,
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  itemCount: pages.length,
                  itemBuilder: (context, i) => _PageImage(page: pages[i]),
                ),
              ),
              if (_chromeVisible) ...[
                _TopBar(
                  title: 'Chapter',
                  currentPage: _currentPage + 1,
                  totalPages: pages.length,
                  onBack: () => Navigator.of(context).pop(),
                ),
                _BottomBar(
                  currentPage: _currentPage + 1,
                  totalPages: pages.length,
                  onPrev: _currentPage > 0
                      ? () => _pageController.previousPage(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                  )
                      : null,
                  onNext: _currentPage < pages.length - 1
                      ? () => _pageController.nextPage(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                  )
                      : null,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _PageImage extends StatelessWidget {
  const _PageImage({required this.page});

  final PageRef page;

  @override
  Widget build(BuildContext context) {
    final isLocal = page.url.startsWith('file://');
    final image = isLocal
        ? Image.file(
      File(page.url.substring('file://'.length)),
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const Center(
        child: Icon(Icons.broken_image, color: Colors.white54, size: 48),
      ),
    )
        : Image.network(
      page.url,
      fit: BoxFit.contain,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Center(
          child: CircularProgressIndicator(
            value: progress.expectedTotalBytes != null
                ? progress.cumulativeBytesLoaded /
                progress.expectedTotalBytes!
                : null,
          ),
        );
      },
      errorBuilder: (_, _, _) => const Center(
        child: Icon(Icons.broken_image, color: Colors.white54, size: 48),
      ),
    );

    return InteractiveViewer(
      maxScale: 4.0,
      child: Center(child: image),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.currentPage,
    required this.totalPages,
    required this.onBack,
  });

  final String title;
  final int currentPage;
  final int totalPages;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        color: Colors.black.withValues(alpha: 0.6),
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top,
          left: 4,
          right: 12,
          bottom: 4,
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: onBack,
            ),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '$currentPage / $totalPages',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.currentPage,
    required this.totalPages,
    required this.onPrev,
    required this.onNext,
  });

  final int currentPage;
  final int totalPages;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        color: Colors.black.withValues(alpha: 0.6),
        padding: EdgeInsets.only(
          left: 12,
          right: 12,
          top: 8,
          bottom: MediaQuery.of(context).padding.bottom + 8,
        ),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, color: Colors.white),
              onPressed: onPrev,
            ),
            Expanded(
              child: Text(
                'Page $currentPage of $totalPages',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right, color: Colors.white),
              onPressed: onNext,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReaderError extends StatelessWidget {
  const _ReaderError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = error is AppFailure ? error as AppFailure : null;
    final message =
        failure?.userMessage ?? 'Could not load pages.\n$error';
    final icon = failure == null
        ? Icons.error_outline
        : switch (failure) {
      OfflineFailure() => Icons.wifi_off,
      TimeoutFailure() => Icons.hourglass_bottom,
      RateLimitFailure() => Icons.timer_outlined,
      NotFoundFailure() => Icons.search_off,
      ServerFailure() => Icons.cloud_off,
      BadRequestFailure() => Icons.warning_amber,
      UnknownFailure() => Icons.error_outline,
    };
    final showRetry = failure?.canRetry ?? true;

    return Container(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white70, size: 48),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              if (showRetry) ...[
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Reader-specific offline view.
///
/// Shown when the chapter isn't downloaded AND the network is unreachable.
/// The generic [AppFailure.userMessage] for [OfflineFailure] ("You're
/// offline. Your Library and Downloads still work.") is technically accurate
/// but doesn't answer "why can't I read this?" — this does.
///
/// A downloaded chapter never hits this view: `GetChapterPages` returns
/// local file refs before the network is ever touched, so the provider
/// resolves successfully even in airplane mode.
class _ReaderOfflineNotice extends StatelessWidget {
  const _ReaderOfflineNotice({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, color: Colors.white70, size: 48),
              const SizedBox(height: 16),
              const Text(
                "This chapter isn't downloaded",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Connect to the internet to read it, or download it '
                    'from the Detail screen when you have a connection.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
