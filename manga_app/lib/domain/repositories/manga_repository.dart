import '../entities/chapter.dart';
import '../entities/manga.dart';
import '../entities/manga_key.dart';
import '../entities/page_ref.dart';

/// Remote data source for manga. Every method here is expected to hit the
/// network (the Cloudflare Worker, in this app's case) and fail with an
/// exception on error.
///
/// Domain depends on this interface. The actual implementation (Data layer)
/// will call the Worker. Tests and early stages use a FakeMangaRepository.
///
/// Why an interface instead of just a concrete class:
///   - **Swap implementations** — fake → real → test double, without touching
///     any use case or screen.
///   - **Testable without HTTP** — unit-test every use case in milliseconds.
///   - **One place to look for "what can this app do remotely."**
abstract class MangaRepository {
  /// Search mangas by title. [sourceId] scopes the query so the same title
  /// on two sources is not confused.
  Future<List<Manga>> search({
    required String query,
    required String sourceId,
  });

  /// Fetch full manga info + its chapter list. Callers usually need both
  /// together, so one call returns both.
  Future<({Manga manga, List<Chapter> chapters})> getMangaDetail(MangaKey key);

  /// Fetch the ordered page references for a chapter. [quality] is one of
  /// "data" or "data-saver" (source-dependent).
  Future<List<PageRef>> getChapterPages({
    required MangaKey mangaKey,
    required String chapterId,
    required String quality,
  });
}