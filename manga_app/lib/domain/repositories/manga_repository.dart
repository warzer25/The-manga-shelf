import '../entities/chapter.dart';
import '../entities/manga.dart';
import '../entities/manga_key.dart';
import '../entities/page_ref.dart';
import '../entities/tag.dart';

abstract class MangaRepository {
  Future<List<Manga>> search({
    required String query,
    required String sourceId,
    String? sort,
    List<String> tags = const [],
    int offset = 0,
    bool nsfwEnabled = false,
  });

  Future<({Manga manga, List<Chapter> chapters})> getMangaDetail(MangaKey key);

  Future<List<PageRef>> getChapterPages({
    required MangaKey mangaKey,
    required String chapterId,
    required String quality,
  });

  Future<List<Tag>> getTags({required String sourceId});
}