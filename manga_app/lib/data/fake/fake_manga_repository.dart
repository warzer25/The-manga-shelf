import '../../domain/entities/chapter.dart';
import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/page_ref.dart';
import '../../domain/entities/tag.dart';
import '../../domain/repositories/manga_repository.dart';

class FakeMangaRepository implements MangaRepository {
  FakeMangaRepository({this.latency = Duration.zero});

  final Duration latency;

  static const _sourceId = 'mangadex';

  static const _manga1 = Manga(
    key: MangaKey(
      sourceId: _sourceId,
      mangaId: 'a1c7c817-4e59-43b7-9365-09675a149a6f',
    ),
    title: 'One Piece',
    coverUrl: 'https://placehold.co/300x400/1e3a8a/ffffff?text=One+Piece',
    author: 'Eiichiro Oda',
    status: 'ongoing',
    description: 'A boy chases the ultimate treasure across the Grand Line.',
    lastChapter: '1100',
  );

  static const _manga2 = Manga(
    key: MangaKey(
      sourceId: _sourceId,
      mangaId: 'b2d8d928-5f6a-44c8-9476-1a786b25bba7',
    ),
    title: 'Berserk',
    coverUrl: 'https://placehold.co/300x400/7f1d1d/ffffff?text=Berserk',
    author: 'Kentaro Miura',
    status: 'ongoing',
    description: 'A lone mercenary struggles against fate and demons.',
    lastChapter: '374',
  );

  static const _manga3 = Manga(
    key: MangaKey(
      sourceId: _sourceId,
      mangaId: 'c3e9ea39-6a7b-45d9-a587-2b897c36ccb8',
    ),
    title: 'Vinland Saga',
    coverUrl: 'https://placehold.co/300x400/365314/ffffff?text=Vinland+Saga',
    author: 'Makoto Yukimura',
    status: 'completed',
    description: 'A Viking seeks revenge, then meaning.',
    lastChapter: '213',
  );

  static const _allMangas = [_manga1, _manga2, _manga3];

  @override
  Future<List<Manga>> search({
    required String query,
    required String sourceId,
    String? sort,
    List<String> tags = const [],
    int offset = 0,
    bool nsfwEnabled = false,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (sourceId != _sourceId) return const [];
    if (tags.isNotEmpty) return const [];

    final q = query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _allMangas
        : _allMangas
        .where((m) => m.title.toLowerCase().contains(q))
        .toList(growable: false);

    const pageSize = 2;
    if (offset >= filtered.length) return const [];
    return filtered.skip(offset).take(pageSize).toList(growable: false);
  }

  @override
  Future<({Manga manga, List<Chapter> chapters})> getMangaDetail(
      MangaKey key,
      ) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final manga = _allMangas.firstWhere(
          (m) => m.key == key,
      orElse: () => throw StateError('FakeMangaRepository: unknown manga $key'),
    );
    return (manga: manga, chapters: _chaptersFor(key));
  }

  @override
  Future<List<PageRef>> getChapterPages({
    required MangaKey mangaKey,
    required String chapterId,
    required String quality,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return List<PageRef>.generate(20, (i) {
      return PageRef(
        index: i,
        url: 'https://placehold.co/800x1200/'
            '${(i * 37) % 255}/ffffff?text=Page+${i + 1}',
        quality: quality,
      );
    });
  }

  @override
  Future<List<Tag>> getTags({required String sourceId}) async {
    return const [];
  }

  List<Chapter> _chaptersFor(MangaKey key) {
    return List<Chapter>.generate(5, (i) {
      return Chapter(
        mangaKey: key,
        chapterId: '${key.mangaId}-ch-${i + 1}',
        number: '${i + 1}',
        title: 'Chapter ${i + 1}',
        pageCount: 20,
      );
    });
  }
}