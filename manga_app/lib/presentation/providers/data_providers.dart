import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/chapter.dart';
import '../../domain/entities/download_record.dart';
import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/page_ref.dart';
import '../../domain/entities/reading_progress.dart';
import '../../domain/entities/tag.dart';
import 'repository_providers.dart';
import 'settings_provider.dart';
import 'usecase_providers.dart';

const defaultSourceId = 'mangadex';
const defaultQuality = 'data-saver';

final preferredSourceIdProvider = Provider<String>((ref) {
  return ref.watch(settingsProvider.select((s) => s.preferredSourceId));
});

final qualityProvider = Provider<String>((ref) {
  return ref.watch(settingsProvider.select((s) => s.quality));
});

// ═══════════════════════════════════════════════════════════════════
// HOME — discover sections
// ═══════════════════════════════════════════════════════════════════

final trendingProvider = FutureProvider.autoDispose<List<Manga>>((ref) async {
  final useCase = ref.watch(searchMangaProvider);
  final sourceId = ref.watch(preferredSourceIdProvider);
  return useCase.execute(query: '', sourceId: sourceId, sort: 'trending');
});

final newChaptersProvider =
    FutureProvider.autoDispose<List<Manga>>((ref) async {
  final useCase = ref.watch(searchMangaProvider);
  final sourceId = ref.watch(preferredSourceIdProvider);
  return useCase.execute(query: '', sourceId: sourceId, sort: 'new');
});

final topRatedProvider = FutureProvider.autoDispose<List<Manga>>((ref) async {
  final useCase = ref.watch(searchMangaProvider);
  final sourceId = ref.watch(preferredSourceIdProvider);
  return useCase.execute(query: '', sourceId: sourceId, sort: 'top');
});

final recentlyAddedProvider =
    FutureProvider.autoDispose<List<Manga>>((ref) async {
  final useCase = ref.watch(searchMangaProvider);
  final sourceId = ref.watch(preferredSourceIdProvider);
  return useCase.execute(query: '', sourceId: sourceId, sort: 'recent');
});

// ═══════════════════════════════════════════════════════════════════
// SEARCH — query + sort + tags
// ═══════════════════════════════════════════════════════════════════

/// Args for [searchResultsProvider]. Equatable so tags (a List) compare
/// by value, not by reference — otherwise the family cache breaks.
class SearchArgs extends Equatable {
  const SearchArgs({
    required this.query,
    this.sort,
    this.tags = const [],
  });

  final String query;
  final String? sort;
  final List<String> tags;

  @override
  List<Object?> get props => [query, sort, tags];
}

final searchResultsProvider = FutureProvider.autoDispose
    .family<List<Manga>, SearchArgs>((ref, args) async {
  final hasQuery = args.query.trim().isNotEmpty;
  final hasSort = args.sort != null && args.sort!.isNotEmpty;
  final hasTags = args.tags.isNotEmpty;
  if (!hasQuery && !hasSort && !hasTags) return const <Manga>[];

  final useCase = ref.watch(searchMangaProvider);
  final sourceId = ref.watch(preferredSourceIdProvider);
  return useCase.execute(
    query: args.query.trim(),
    sourceId: sourceId,
    sort: args.sort,
    tags: args.tags,
  );
});

// ═══════════════════════════════════════════════════════════════════
// TAGS — fetched once per session, grouped in UI
// ═══════════════════════════════════════════════════════════════════

/// Not autoDispose — cached for the session. Tags are static on MangaDex.
final tagsProvider = FutureProvider<List<Tag>>((ref) async {
  final useCase = ref.watch(getTagsProvider);
  final sourceId = ref.watch(preferredSourceIdProvider);
  return useCase.execute(sourceId: sourceId);
});

/// User's currently selected tag IDs on the Search screen.
/// Lives at the provider level so the inline chip row and the bottom
/// sheet stay in sync without prop drilling.
class SelectedFilterTagsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void set(Set<String> tags) => state = tags;

  void clear() => state = const <String>{};
}

final selectedFilterTagsProvider =
NotifierProvider<SelectedFilterTagsNotifier, Set<String>>(
  SelectedFilterTagsNotifier.new,
);
// ═══════════════════════════════════════════════════════════════════
// DETAIL
// ═══════════════════════════════════════════════════════════════════

final mangaDetailProvider = FutureProvider.autoDispose
    .family<({Manga manga, List<Chapter> chapters}), MangaKey>((ref, key) async {
  final useCase = ref.watch(getMangaDetailProvider);
  return useCase.execute(key);
});

// ═══════════════════════════════════════════════════════════════════
// FAVORITES
// ═══════════════════════════════════════════════════════════════════

final favoritesProvider = StreamProvider<List<Manga>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchFavorites();
});

final isFavoriteProvider =
    Provider.autoDispose.family<bool, MangaKey>((ref, key) {
  final favorites = ref.watch(favoritesProvider).value ?? const <Manga>[];
  return favorites.any((m) => m.key == key);
});

// ═══════════════════════════════════════════════════════════════════
// CONTINUE READING
// ═══════════════════════════════════════════════════════════════════

final continueReadingProvider =
    StreamProvider<List<ReadingProgress>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchContinueReading();
});

// ═══════════════════════════════════════════════════════════════════
// DOWNLOADS
// ═══════════════════════════════════════════════════════════════════

final downloadsProvider = StreamProvider<List<DownloadRecord>>((ref) {
  final repo = ref.watch(downloadRepositoryProvider);
  return repo.watchAllDownloads();
});

final storageUsedProvider = Provider<int>((ref) {
  final downloads =
      ref.watch(downloadsProvider).value ?? const <DownloadRecord>[];
  return downloads.fold<int>(0, (sum, d) => sum + d.sizeBytes);
});

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

// ═══════════════════════════════════════════════════════════════════
// READER
// ═══════════════════════════════════════════════════════════════════

final chapterPagesProvider = FutureProvider.autoDispose.family<
    List<PageRef>,
    ({MangaKey mangaKey, String chapterId, String quality})>((ref, args) async {
  final useCase = ref.watch(getChapterPagesProvider);
  return useCase.execute(
    mangaKey: args.mangaKey,
    chapterId: args.chapterId,
    quality: args.quality,
  );
});