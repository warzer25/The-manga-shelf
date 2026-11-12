import 'package:equatable/equatable.dart';

import 'manga_key.dart';

class Manga extends Equatable {
  const Manga({
    required this.key,
    required this.title,
    required this.coverUrl,
    this.author,
    this.status,
    this.description,
    this.lastChapter,
  });

  final MangaKey key;
  final String title;
  final String coverUrl;
  final String? author;
  final String? status;
  final String? description;

  /// Latest chapter number as a string (e.g., `"160"`). Null for manga with
  /// no published chapters yet.
  final String? lastChapter;

  @override
  List<Object?> get props =>
      [key, title, coverUrl, author, status, description, lastChapter];
}