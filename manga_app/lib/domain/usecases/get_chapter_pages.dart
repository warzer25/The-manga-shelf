import '../entities/manga_key.dart';
import '../entities/page_ref.dart';
import '../repositories/manga_repository.dart';

/// Fetch the ordered page references for a chapter — used for **online
/// reading**, not for downloading. Downloads go through [QueueDownload].
///
/// The separation matters because reading and downloading have different
/// storage implications (reading → stream, no storage; downloading → cache
/// to Upstash + write files to disk).
class GetChapterPages {
  const GetChapterPages(this._mangaRepository);

  final MangaRepository _mangaRepository;

  Future<List<PageRef>> execute({
    required MangaKey mangaKey,
    required String chapterId,
    required String quality,
  }) {
    return _mangaRepository.getChapterPages(
      mangaKey: mangaKey,
      chapterId: chapterId,
      quality: quality,
    );
  }
}