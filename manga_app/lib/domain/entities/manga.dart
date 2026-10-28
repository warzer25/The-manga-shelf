import 'package:equatable/equatable.dart';

import 'manga_key.dart';

/// A manga as the user sees it in lists, search results, and the library.
///
/// Intentionally lean — this is the *summary* shape. The Reader and Detail
/// screen need [Chapter] objects, which come from [MangaRepository.getChapters],
/// not from this entity.
class Manga extends Equatable {
  const Manga({
    required this.key,
    required this.title,
    required this.coverUrl,
    this.author,
    this.status,
    this.description,
  });

  final MangaKey key;

  /// Human-readable title. Stored denormalized so the Library screen can
  /// render favorites without any network call.
  final String title;

  /// Cover image URL. Also denormalized for offline library rendering.
  final String coverUrl;

  /// Author name, if the source provides it.
  final String? author;

  /// Status string as the source reports it (e.g. "ongoing", "completed").
  /// Kept as [String] rather than an enum because source values vary.
  final String? status;

  /// Short synopsis, shown on the Detail screen. May be null for sources
  /// that don't provide one.
  final String? description;

  @override
  List<Object?> get props => [key, title, coverUrl, author, status, description];
}