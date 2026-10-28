import '../entities/manga.dart';
import '../repositories/manga_repository.dart';

/// Search mangas by title, scoped to a source.
///
/// Thin wrapper around [MangaRepository.search] — but the wrapper is the
/// point: screens call this use case, not the repository. Later, if you need
/// to add caching, rate-limiting, or result post-processing, it happens here
/// and no screen changes.
class SearchManga {
  const SearchManga(this._mangaRepository);

  final MangaRepository _mangaRepository;

  Future<List<Manga>> execute({
    required String query,
    required String sourceId,
  }) {
    return _mangaRepository.search(query: query, sourceId: sourceId);
  }
}