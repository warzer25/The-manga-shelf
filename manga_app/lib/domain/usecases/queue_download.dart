import '../entities/manga_key.dart';
import '../repositories/download_repository.dart';
import '../repositories/manga_repository.dart';

/// Start (or resume) a chapter download.
///
/// Orchestrates three things:
///   1. Skips entirely if the chapter is already complete on disk.
///   2. Fetches the page URLs via [MangaRepository] — the only network call
///      this use case makes.
///   3. Hands the pages to [DownloadRepository], which runs the actual
///      download in the background. **This method returns as soon as the
///      chapter is enqueued**, not when the download finishes.
///
/// The UI learns about progress via `DownloadRepository.watchProgress()`, not
/// via this method's return. If the download fails mid-flight, that failure
/// arrives as a stream event — not as a thrown exception here.
class QueueDownload {
  const QueueDownload(this._mangaRepository, this._downloadRepository);

  final MangaRepository _mangaRepository;
  final DownloadRepository _downloadRepository;

  Future<void> execute({
    required MangaKey mangaKey,
    required String chapterId,
    required String quality,
  }) async {
    // 1. Skip if already complete.
    final existing =
    await _downloadRepository.getRecord(mangaKey, chapterId);
    if (existing != null && existing.isComplete) return;

    // 2. Fetch page URLs — the one network call in this flow.
    final pages = await _mangaRepository.getChapterPages(
      mangaKey: mangaKey,
      chapterId: chapterId,
      quality: quality,
    );

    // 3. Hand off to the queue. Returns immediately.
    await _downloadRepository.enqueue(
      mangaKey: mangaKey,
      chapterId: chapterId,
      pages: pages,
    );
  }
}