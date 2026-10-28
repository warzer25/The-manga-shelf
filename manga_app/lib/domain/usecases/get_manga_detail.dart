import '../entities/chapter.dart';
import '../entities/manga.dart';
import '../entities/manga_key.dart';
import '../repositories/manga_repository.dart';

/// Fetch full manga info + chapter list.
///
/// Returns a Dart record: `(manga: Manga, chapters: List<Chapter>)`. The
/// caller destructures it with `(manga: m, chapters: c) = await execute(...)`.
///
/// Why a record instead of a wrapper class: the caller needs both pieces
/// together at the same time, so returning them together avoids a second call
/// and avoids inventing a "MangaDetail" class that only exists to be
/// immediately unpacked.
class GetMangaDetail {
  const GetMangaDetail(this._mangaRepository);

  final MangaRepository _mangaRepository;

  Future<({Manga manga, List<Chapter> chapters})> execute(MangaKey key) {
    return _mangaRepository.getMangaDetail(key);
  }
}