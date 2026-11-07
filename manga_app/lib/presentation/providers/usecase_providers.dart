import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/usecases/get_chapter_pages.dart';
import '../../domain/usecases/get_manga_detail.dart';
import '../../domain/usecases/queue_download.dart';
import '../../domain/usecases/save_progress.dart';
import '../../domain/usecases/search_manga.dart';
import '../../domain/usecases/toggle_favorite.dart';
import 'repository_providers.dart';

/// Use case providers — one `Provider` per use case.
///
/// Use cases are stateless, so plain `Provider` is correct. They are pure DI
/// wiring: nothing to watch here, callers use `ref.read(...)` in callbacks.
final searchMangaProvider = Provider<SearchManga>((ref) {
  return SearchManga(ref.watch(mangaRepositoryProvider));
});

final getMangaDetailProvider = Provider<GetMangaDetail>((ref) {
  return GetMangaDetail(ref.watch(mangaRepositoryProvider));
});

final getChapterPagesProvider = Provider<GetChapterPages>((ref) {
  return GetChapterPages(
    ref.watch(mangaRepositoryProvider),
    ref.watch(downloadRepositoryProvider),
  );
});

final toggleFavoriteProvider = Provider<ToggleFavorite>((ref) {
  return ToggleFavorite(ref.watch(libraryRepositoryProvider));
});

final saveProgressProvider = Provider<SaveProgress>((ref) {
  return SaveProgress(ref.watch(libraryRepositoryProvider));
});

final queueDownloadProvider = Provider<QueueDownload>((ref) {
  return QueueDownload(
    ref.watch(mangaRepositoryProvider),
    ref.watch(downloadRepositoryProvider),
  );
});