import '../../domain/entities/chapter.dart';
import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/page_ref.dart';
import '../../domain/entities/tag.dart';
import '../../domain/repositories/manga_repository.dart';
import 'manga_api_client.dart';

class MangaRepositoryImpl implements MangaRepository {
  MangaRepositoryImpl(this._api);

  final MangaApiClient _api;

  @override
  Future<List<Manga>> search({
    required String query,
    required String sourceId,
    String? sort,
    List<String> tags = const [],
    int offset = 0,
    bool nsfwEnabled = false,
  }) async {
    final items = await _api.search(
      query: query,
      sourceId: sourceId,
      sort: sort,
      tags: tags,
      offset: offset,
      nsfwEnabled: nsfwEnabled,
    );
    return items.map(_mapManga).toList(growable: false);
  }

  @override
  Future<({Manga manga, List<Chapter> chapters})> getMangaDetail(
      MangaKey key,
      ) async {
    final mangaJson = await _api.getMangaInfo(
      sourceId: key.sourceId,
      mangaId: key.mangaId,
    );
    final chaptersJson = await _api.getChapterList(
      sourceId: key.sourceId,
      mangaId: key.mangaId,
    );

    final manga = _mapManga(mangaJson);
    final chapters = chaptersJson
        .map((c) => _mapChapter(c, key))
        .toList(growable: false);

    return (manga: manga, chapters: chapters);
  }

  @override
  Future<List<PageRef>> getChapterPages({
    required MangaKey mangaKey,
    required String chapterId,
    required String quality,
  }) async {
    final pagesJson = await _api.getChapterPages(
      sourceId: mangaKey.sourceId,
      chapterId: chapterId,
      quality: quality,
    );
    return pagesJson.map(_mapPageRef).toList(growable: false);
  }

  @override
  Future<List<Tag>> getTags({required String sourceId}) async {
    final items = await _api.getTags(sourceId: sourceId);
    return items
        .map((j) => Tag(
      id: j['id'] as String,
      name: j['name'] as String,
      group: j['group'] as String,
    ))
        .toList(growable: false);
  }

  Manga _mapManga(Map<String, dynamic> j) {
    final lastChapterRaw = j['lastChapter'] as String?;
    final lastChapter =
    (lastChapterRaw != null && lastChapterRaw.trim().isNotEmpty)
        ? lastChapterRaw
        : null;

    return Manga(
      key: MangaKey(
        sourceId: j['sourceId'] as String,
        mangaId: j['mangaId'] as String,
      ),
      title: (j['title'] as String?)?.trim().isNotEmpty == true
          ? j['title'] as String
          : 'Untitled',
      coverUrl: j['coverUrl'] as String? ?? '',
      author: j['author'] as String?,
      status: j['status'] as String?,
      description: j['description'] as String?,
      lastChapter: lastChapter,
    );
  }

  Chapter _mapChapter(Map<String, dynamic> j, MangaKey parentKey) {
    return Chapter(
      mangaKey: parentKey,
      chapterId: j['chapterId'] as String,
      number: j['number'] as String? ?? '?',
      title: j['title'] as String?,
      pageCount: j['pageCount'] as int?,
      publishedAt: _parseDate(j['publishedAt']),
    );
  }

  PageRef _mapPageRef(Map<String, dynamic> j) {
    return PageRef(
      index: j['index'] as int,
      url: j['url'] as String,
      quality: j['quality'] as String? ?? 'data-saver',
    );
  }

  DateTime? _parseDate(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }
}