import '../entities/chapter.dart';
import '../entities/manga.dart';
import '../entities/manga_key.dart';
import '../repositories/download_repository.dart';
import '../repositories/manga_repository.dart';

/// Start (or resume) a chapter download.
///
/// Takes the full [Manga] and [Chapter] (not just their IDs) so the
/// denormalized metadata (title, chapter number, chapter title) can flow
/// into the [DownloadRecord] — needed for the Downloads screen to render
/// without any further lookups.
///
/// Flow:
///   1. Skip if already complete on disk.
///   2. Fetch page URLs via [MangaRepository] — the one network call.
///   3. Hand off to [DownloadRepository], which runs the download in the
///      background. **This method returns as soon as the chapter is
///      enqueued**, not when the download finishes.
class QueueDownload {
  const QueueDownload(this._mangaRepository, this._downloadRepository);

  final MangaRepository _mangaRepository;
  final DownloadRepository _downloadRepository;

  Future<void> execute({
    required Manga manga,
    required Chapter chapter,
    required String quality,
  }) async {
    // 1. Skip if already complete.
    final existing =
    await _downloadRepository.getRecord(manga.key, chapter.chapterId);
    if (existing != null && existing.isComplete) return;

    // 2. Fetch page URLs — the one network call in this flow.
    final pages = await _mangaRepository.getChapterPages(
      mangaKey: manga.key,
      chapterId: chapter.chapterId,
      quality: quality,
    );

    // 3. Hand off to the queue. Returns immediately.
    await _downloadRepository.enqueue(
      mangaKey: manga.key,
      chapterId: chapter.chapterId,
      mangaTitle: manga.title,
      chapterNumber: chapter.number,
      chapterTitle: chapter.title,
      pages: pages,
    );
  }

  /// Resume a paused or failed download.
  ///
  /// Re-fetches the manga detail and chapter so we have fresh page URLs —
  /// any stale URLs from a prior session are re-resolved. Then calls
  /// [execute], which skips pages already on disk.
  Future<void> resume({
    required MangaKey mangaKey,
    required String chapterId,
    required String quality,
  }) async {
    final detail = await _mangaRepository.getMangaDetail(mangaKey);
    final chapter = detail.chapters.firstWhere(
          (c) => c.chapterId == chapterId,
      orElse: () => throw StateError('Chapter $chapterId not found'),
    );
    await execute(manga: detail.manga, chapter: chapter, quality: quality);
  }
}