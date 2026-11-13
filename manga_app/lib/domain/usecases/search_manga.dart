import '../entities/manga.dart';
import '../repositories/manga_repository.dart';

class SearchManga {
  const SearchManga(this._mangaRepository);

  final MangaRepository _mangaRepository;

  Future<List<Manga>> execute({
    required String query,
    required String sourceId,
    String? sort,
    List<String> tags = const [],
    int offset = 0,
    bool nsfwEnabled = false,
  }) {
    return _mangaRepository.search(
      query: query,
      sourceId: sourceId,
      sort: sort,
      tags: tags,
      offset: offset,
      nsfwEnabled: nsfwEnabled,
    );
  }
}