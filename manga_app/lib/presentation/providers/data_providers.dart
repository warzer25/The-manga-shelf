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

/// Global NSFW toggle.
///
/// When true, search requests include `erotica` and `pornographic` content
/// ratings from MangaDex. Session-only — resets to false on app restart
/// (deliberate: sensitive preference, opt-in per session).
class NsfwChipNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;

  void set(bool value) => state = value;
}

final nsfwChipProvider =
NotifierProvider<NsfwChipNotifier, bool>(NsfwChipNotifier.new);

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
// SEARCH — paginated infinite scroll
// ═══════════════════════════════════════════════════════════════════

class SearchArgs extends Equatable {
  const SearchArgs({
    required this.query,
    this.sort,
    this.tags = const [],
    this.nsfwEnabled = false,
  });

  final String query;
  final String? sort;
  final List<String> tags;
  final bool nsfwEnabled;

  bool get isEmpty =>
      query.trim().isEmpty &&
          tags.isEmpty &&
          (sort == null || sort!.isEmpty) &&
          !nsfwEnabled;

  @override
  List<Object?> get props => [query, sort, tags, nsfwEnabled];
}

class SearchPaginationState {
  const SearchPaginationState({
    required this.items,
    required this.hasMore,
    required this.isLoadingMore,
    this.initialLoading = false,
    this.initialError,
    this.loadMoreError,
  });

  const SearchPaginationState.initial()
      : items = const [],
        hasMore = false,
        isLoadingMore = false,
        initialLoading = true,
        initialError = null,
        loadMoreError = null;

  const SearchPaginationState.empty()
      : items = const [],
        hasMore = false,
        isLoadingMore = false,
        initialLoading = false,
        initialError = null,
        loadMoreError = null;

  final List<Manga> items;
  final bool hasMore;
  final bool isLoadingMore;
  final bool initialLoading;
  final Object? initialError;
  final Object? loadMoreError;

  SearchPaginationState copyWith({
    List<Manga>? items,
    bool? hasMore,
    bool? isLoadingMore,
    bool? initialLoading,
    Object? initialError,
    Object? loadMoreError,
    bool clearInitialError = false,
    bool clearLoadMoreError = false,
  }) {
    return SearchPaginationState(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      initialLoading: initialLoading ?? this.initialLoading,
      initialError:
      clearInitialError ? null : (initialError ?? this.initialError),
      loadMoreError:
      clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
    );
  }
}

const int _searchPageSize = 20;

class SearchPaginationNotifier extends Notifier<SearchPaginationState> {
  SearchPaginationNotifier(this.args);

  final SearchArgs args;
  bool _disposed = false;

  @override
  SearchPaginationState build() {
    ref.onDispose(() => _disposed = true);
    // Empty args → return empty state synchronously from build().
    // Setting `state` inside build() is illegal in Riverpod and would
    // leave the notifier stuck on `initialLoading: true` forever.
    if (args.isEmpty) {
      return const SearchPaginationState.empty();
    }
    _loadInitial();
    return const SearchPaginationState.initial();
  }

  Future<void> _loadInitial() async {
    // args is guaranteed non-empty here (checked in build).
    try {
      final useCase = ref.read(searchMangaProvider);
      final sourceId = ref.read(preferredSourceIdProvider);
      final items = await useCase.execute(
        query: args.query.trim(),
        sourceId: sourceId,
        sort: args.sort,
        tags: args.tags,
        offset: 0,
        nsfwEnabled: args.nsfwEnabled,
      );
      if (_disposed) return;
      state = SearchPaginationState(
        items: items,
        hasMore: items.length >= _searchPageSize,
        isLoadingMore: false,
        initialLoading: false,
      );
    } catch (e) {
      if (_disposed) return;
      state = SearchPaginationState(
        items: const [],
        hasMore: false,
        isLoadingMore: false,
        initialLoading: false,
        initialError: e,
      );
    }
  }

  Future<void> loadMore() async {
    final current = state;
    if (!current.hasMore) return;
    if (current.isLoadingMore) return;
    if (current.loadMoreError != null) return;

    state = current.copyWith(isLoadingMore: true);

    try {
      final useCase = ref.read(searchMangaProvider);
      final sourceId = ref.read(preferredSourceIdProvider);
      final more = await useCase.execute(
        query: args.query.trim(),
        sourceId: sourceId,
        sort: args.sort,
        tags: args.tags,
        offset: current.items.length,
        nsfwEnabled: args.nsfwEnabled,
      );
      if (_disposed) return;
      state = state.copyWith(
        items: [...current.items, ...more],
        hasMore: more.length >= _searchPageSize,
        isLoadingMore: false,
        clearLoadMoreError: true,
      );
    } catch (e) {
      if (_disposed) return;
      state = state.copyWith(
        isLoadingMore: false,
        loadMoreError: e,
      );
    }
  }

  Future<void> retryLoadMore() async {
    state = state.copyWith(clearLoadMoreError: true);
    await loadMore();
  }
}

final searchPaginationProvider = NotifierProvider.autoDispose
    .family<SearchPaginationNotifier, SearchPaginationState, SearchArgs>(
  SearchPaginationNotifier.new,
);

// ═══════════════════════════════════════════════════════════════════
// TAGS
// ═══════════════════════════════════════════════════════════════════

final tagsProvider = FutureProvider<List<Tag>>((ref) async {
  final useCase = ref.watch(getTagsProvider);
  final sourceId = ref.watch(preferredSourceIdProvider);
  return useCase.execute(sourceId: sourceId);
});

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