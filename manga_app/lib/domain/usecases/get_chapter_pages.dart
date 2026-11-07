import '../entities/manga_key.dart';
import '../entities/page_ref.dart';
import '../repositories/download_repository.dart';
import '../repositories/manga_repository.dart';

/// Fetch ordered page refs for a chapter.
///
/// **Local-first:** if the chapter is fully downloaded, returns `file://`
/// refs from disk — no network, works in airplane mode. Otherwise falls
/// back to the remote repository (the Worker `/pages` endpoint).
///
/// This single method is why offline reading works. The Reader doesn't
/// know or care where the pages came from — it just renders the list.
class GetChapterPages {
  const GetChapterPages(this._mangaRepository, this._downloadRepository);

  final MangaRepository _mangaRepository;
  final DownloadRepository _downloadRepository;

  Future<List<PageRef>> execute({
    required MangaKey mangaKey,
    required String chapterId,
    required String quality,
  }) async {
    final local = await _downloadRepository.getLocalPages(mangaKey, chapterId);
    if (local != null) return local;

    return _mangaRepository.getChapterPages(
      mangaKey: mangaKey,
      chapterId: chapterId,
      quality: quality,
    );
  }
}