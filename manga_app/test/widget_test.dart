import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:manga_app/data/fake/fake_manga_repository.dart';
import 'package:manga_app/domain/entities/manga_key.dart';
import 'package:manga_app/presentation/providers/repository_providers.dart';
import 'package:manga_app/presentation/providers/usecase_providers.dart';

void main() {
  group('FakeMangaRepository', () {
    test('search returns all mangas for an empty query', () async {
      final repo = FakeMangaRepository();
      final results = await repo.search(query: '', sourceId: 'mangadex');
      expect(results, hasLength(3));
    });

    test('search filters by title', () async {
      final repo = FakeMangaRepository();
      final results = await repo.search(
        query: 'piece',
        sourceId: 'mangadex',
      );
      expect(results, hasLength(1));
      expect(results.single.title, 'One Piece');
    });

    test('getMangaDetail returns manga + chapters', () async {
      final repo = FakeMangaRepository();
      const key = MangaKey(
        sourceId: 'mangadex',
        mangaId: 'a1c7c817-4e59-43b7-9365-09675a149a6f',
      );
      final detail = await repo.getMangaDetail(key);
      expect(detail.manga.title, 'One Piece');
      expect(detail.chapters, hasLength(5));
    });
  });

  group('Provider graph', () {
    test('use case resolves through providers and returns data', () async {
      final container = ProviderContainer(
        overrides: [
          mangaRepositoryProvider.overrideWithValue(FakeMangaRepository()),
        ],
      );
      addTearDown(container.dispose);

      final useCase = container.read(searchMangaProvider);
      final results = await useCase.execute(
        query: 'berserk',
        sourceId: 'mangadex',
      );

      expect(results, hasLength(1));
      expect(results.single.title, 'Berserk');
    });
  });
}