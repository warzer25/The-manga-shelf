import 'package:equatable/equatable.dart';

import 'manga_key.dart';

/// Lifecycle state of a single chapter download.
///
/// [paused] vs [failed] matters:
///   - [paused] was intentionally stopped (or survived an app restart) and
///     can be resumed from [DownloadRecord.pagesDone] without user retry.
///   - [failed] hit an error (network, storage, corruption) and typically
///     needs the user to tap "Retry".
enum DownloadStatus { queued, downloading, paused, done, failed }

/// One chapter's download state. **One record per chapter.**
///
/// This entity is the heart of the offline story. It stores:
///   - **Where the pages are** ([folderPath]) — never the bytes themselves.
///   - **How far the download got** ([pagesDone], [status]) — which is
///     exactly what makes resume possible after an app crash.
///   - **How big it is** ([sizeBytes]) — for storage-cap eviction rules.
///
/// Denormalized [mangaTitle] / [chapterNumber] so the Downloads screen
/// renders without joins against the `favorites` or `mangas` data.
class DownloadRecord extends Equatable {
  const DownloadRecord({
    required this.mangaKey,
    required this.chapterId,
    required this.chapterNumber,
    required this.mangaTitle,
    required this.folderPath,
    required this.pageCount,
    required this.pagesDone,
    required this.status,
    required this.sizeBytes,
    this.chapterTitle,
    this.downloadedAt,
    this.error,
  });

  final MangaKey mangaKey;
  final String chapterId;
  final String chapterNumber;
  final String? chapterTitle;

  /// Denormalized for the Downloads list.
  final String mangaTitle;

  /// Filesystem path to the folder containing page_001.jpg, page_002.jpg, ...
  /// **Never an individual file path** — the folder holds all pages.
  final String folderPath;

  /// Expected total pages.
  final int pageCount;

  /// How many pages are already on disk. Enables resume from pagesDone + 1.
  final int pagesDone;

  final DownloadStatus status;

  /// Total bytes consumed by this chapter's files. Used for storage math
  /// and eviction decisions.
  final int sizeBytes;

  /// Set when status transitions to [DownloadStatus.done]. Null otherwise.
  final DateTime? downloadedAt;

  /// Last error message when status is [DownloadStatus.failed].
  final String? error;

  /// Convenience: are all pages present and the record marked done?
  bool get isComplete =>
      status == DownloadStatus.done && pagesDone >= pageCount;
  DownloadRecord copyWith({
    int? pageCount,
    int? pagesDone,
    DownloadStatus? status,
    int? sizeBytes,
    String? folderPath,
    DateTime? downloadedAt,
    String? error,
    bool clearError = false,
  }) {
    return DownloadRecord(
      mangaKey: mangaKey,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      chapterTitle: chapterTitle,
      mangaTitle: mangaTitle,
      folderPath: folderPath ?? this.folderPath,
      pageCount: pageCount ?? this.pageCount,
      pagesDone: pagesDone ?? this.pagesDone,
      status: status ?? this.status,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      downloadedAt: downloadedAt ?? this.downloadedAt,
      error: clearError ? null : (error ?? this.error),
    );
  }
  @override
  List<Object?> get props => [
    mangaKey,
    chapterId,
    chapterNumber,
    chapterTitle,
    mangaTitle,
    folderPath,
    pageCount,
    pagesDone,
    status,
    sizeBytes,
    downloadedAt,
    error,
  ];
}