import '../entities/download_record.dart';
import '../entities/manga_key.dart';
import '../entities/page_ref.dart';

/// Orchestrates chapter downloads and exposes their lifecycle.
///
/// Reading and downloading are **separate paths** by design:
///   - Reading streams pages via [MangaRepository.getChapterPages].
///   - Downloading goes through here, which fetches bytes, writes files to
///     disk, and records metadata — so the phone can read offline.
///
/// The stream is how the UI learns about progress. A tap to "Download" fires
/// [enqueue] and returns quickly; progress and completion arrive via
/// [watchProgress]. The UI should never poll.
///
/// Why the queue lives in the Data layer (not Domain): it's a stateful,
/// process-based, platform-aware mechanism. Domain only needs to describe
/// the contract — "a chapter can be enqueued, cancelled, deleted."
abstract class DownloadRepository {
  /// Broadcast stream of download progress events for **all** chapters.
  /// Screens filter it (via `select` in Riverpod) to the chapters they care
  /// about. A chapter that has finished downloading is not removed from the
  /// stream's history — the stream only carries in-flight events; completed
  /// records are read via [getRecord] / [getAllDownloads].
  Stream<DownloadProgress> watchProgress();

  /// The stored record for a chapter, or null if never downloaded.
  Future<DownloadRecord?> getRecord(MangaKey mangaKey, String chapterId);
  /// Local page refs if the chapter is fully downloaded (`status == done`).
  ///
  /// Returned [PageRef.url]s use the `file://` scheme — the Reader treats
  /// them as local files instead of network URLs. Returns null if not
  /// downloaded. This is how offline reading works: same [PageRef] shape,
  /// different URL scheme, zero branching in the Reader's page builder
  /// beyond a prefix check.
  Future<List<PageRef>?> getLocalPages(MangaKey mangaKey, String chapterId);
  /// Every download record, sorted by downloadedAt desc (or createdAt if
  /// still in progress). Backed by the `downloads` Hive box.
  Future<List<DownloadRecord>> getAllDownloads();

  /// Live stream of all download records — used by the Downloads screen.
  Stream<List<DownloadRecord>> watchAllDownloads();

  /// Start (or resume) a chapter download. Idempotent: if the chapter is
  /// already `done`, this is a no-op; if it is `failed` or `paused`, it
  /// resumes from [DownloadRecord.pagesDone] + 1.
  /// Start (or resume) a chapter download.
  ///
  /// Takes the denormalized metadata ([mangaTitle], [chapterNumber],
  /// [chapterTitle]) so the Downloads screen can render without joins.
  /// The caller (Detail screen, via [QueueDownload]) already has these
  /// from [MangaRepository.getMangaDetail].
  Future<void> enqueue({
    required MangaKey mangaKey,
    required String chapterId,
    required String mangaTitle,
    required String chapterNumber,
    String? chapterTitle,
    required List<PageRef> pages,
  });

  /// Stop an in-flight or queued download. Pages already written stay on
  /// disk so the record can be resumed later.
  Future<void> cancel(MangaKey mangaKey, String chapterId);

  /// Delete a chapter: removes files from disk and the record from Hive.
  /// Does **not** touch [ReadingProgress] — reading position survives.
  Future<void> delete(MangaKey mangaKey, String chapterId);

  /// Total bytes used by all downloads on disk. For the storage-cap UI.
  Future<int> getStorageUsed();

  /// Remove `downloading` records that survived an app crash. Called on app
  /// startup — converts ghost "downloading" states into `paused` so the
  /// Downloads screen doesn't show spinners forever.
  Future<void> reconcileOnStartup();
}

/// A progress event for one chapter. Emitted repeatedly during download.
///
/// This is a *stream event*, not a persisted entity — the persistent record
/// is [DownloadRecord]. Kept separate because progress events are transient
/// (in-flight), while records are durable.
class DownloadProgress {
  const DownloadProgress({
    required this.mangaKey,
    required this.chapterId,
    required this.status,
    required this.pagesDone,
    required this.pagesTotal,
    this.error,
  });

  final MangaKey mangaKey;
  final String chapterId;
  final DownloadStatus status;
  final int pagesDone;
  final int pagesTotal;
  final String? error;

  double get fraction =>
      pagesTotal == 0 ? 0 : (pagesDone / pagesTotal).clamp(0.0, 1.0);
}