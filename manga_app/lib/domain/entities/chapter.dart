import 'package:equatable/equatable.dart';

import 'manga_key.dart';

/// One chapter of a manga.
///
/// Note [number] is a [String], not an int — real manga include
/// "12.5", "12.1", "Extras", "Omake", etc. Parse only for display sorting;
/// never store as int or you'll lose data.
class Chapter extends Equatable {
  const Chapter({
    required this.mangaKey,
    required this.chapterId,
    required this.number,
    this.title,
    this.pageCount,
    this.publishedAt,
  });

  /// The manga this chapter belongs to. Combined with [chapterId], this
  /// is the key used for downloads and progress.
  final MangaKey mangaKey;

  /// Source-specific chapter ID.
  final String chapterId;

  /// Chapter number as a string. See class doc.
  final String number;

  /// Optional chapter title ("The Beginning", "Endgame").
  final String? title;

  /// Total pages if the source reports it up front. Null when the source
  /// only reveals the page count when you request the chapter itself.
  final int? pageCount;

  /// Publication timestamp from the source, if provided.
  final DateTime? publishedAt;

  @override
  List<Object?> get props =>
      [mangaKey, chapterId, number, title, pageCount, publishedAt];
}