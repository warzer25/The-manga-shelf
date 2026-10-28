import 'package:equatable/equatable.dart';

import 'manga_key.dart';

/// Where the user left off in a manga. **One record per manga** — not per
/// chapter. The "continue reading" shelf shows the last chapter opened;
/// per-chapter history is a separate concern (see future `history` box).
///
/// Stored denormalized: [mangaTitle] and [coverUrl] are copied in so the
/// Library screen can render the shelf with zero joins and zero network.
class ReadingProgress extends Equatable {
  const ReadingProgress({
    required this.mangaKey,
    required this.chapterId,
    required this.chapterNumber,
    required this.pageIndex,
    required this.pageCount,
    required this.mangaTitle,
    required this.coverUrl,
    required this.updatedAt,
    this.chapterTitle,
  });

  final MangaKey mangaKey;
  final String chapterId;

  /// Chapter number as a string — same reasoning as [Chapter.number].
  final String chapterNumber;

  final String? chapterTitle;

  /// Zero-based page position within the chapter.
  final int pageIndex;

  /// Total pages in the chapter — enables the "7 / 20" progress bar.
  final int pageCount;

  /// Denormalized for the continue-reading shelf.
  final String mangaTitle;

  /// Denormalized for the continue-reading shelf thumbnail.
  final String coverUrl;

  /// When this position was last saved. Sort key for the shelf.
  final DateTime updatedAt;

  /// True when the user reached the end of the chapter.
  bool get isComplete => pageIndex >= pageCount - 1;

  @override
  List<Object?> get props => [
    mangaKey,
    chapterId,
    chapterNumber,
    chapterTitle,
    pageIndex,
    pageCount,
    mangaTitle,
    coverUrl,
    updatedAt,
  ];
}