import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/chapter.dart';
import '../../domain/entities/download_record.dart';
import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/page_ref.dart';
import '../../domain/entities/reading_progress.dart';
import 'repository_providers.dart';
import 'settings_provider.dart';
import 'usecase_providers.dart';

/// Default source until the user picks one in Settings.
const defaultSourceId = 'mangadex';

/// Default quality until Settings is wired up.
const defaultQuality = 'data-saver';

/// The user's preferred manga source, extracted from settings.
///
/// Uses `.select` so this only rebuilds when `preferredSourceId` changes —
/// quality/storage changes don't cascade into search re-runs.
final preferredSourceIdProvider = Provider<String>((ref) {
  return ref.watch(settingsProvider.select((s) => s.preferredSourceId));
});

/// The user's preferred image quality, extracted from settings.
///
/// Used by the Reader (on chapter open), the Detail download button (on tap),
/// and the Downloads screen (on resume). Changes apply to *new* operations —
/// already-downloaded chapters keep whatever quality they were saved at.
final qualityProvider = Provider<String>((ref) {
  return ref.watch(settingsProvider.select((s) => s.quality));
});

// ═══════════════════════════════════════════════════════════════════
// HOME + SEARCH
// ═══════════════════════════════════════════════════════════════════

final homeFeedProvider = FutureProvider<List<Manga>>((ref) async {
  final useCase = ref.watch(searchMangaProvider);
  final sourceId = ref.watch(preferredSourceIdProvider);
  return useCase.execute(query: '', sourceId: sourceId);
});

final searchResultsProvider =
FutureProvider.autoDispose.family<List<Manga>, String>((ref, query) async {
  if (query.trim().isEmpty) return const <Manga>[];
  final useCase = ref.watch(searchMangaProvider);
  final sourceId = ref.watch(preferredSourceIdProvider);
  return useCase.execute(query: query, sourceId: sourceId);
});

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

/// Live list of downloaded chapters, backed by the repository's stream.
final downloadsProvider = StreamProvider<List<DownloadRecord>>((ref) {
  final repo = ref.watch(downloadRepositoryProvider);
  return repo.watchAllDownloads();
});

/// Total bytes used by all downloads — derived from [downloadsProvider]
/// so it updates reactively without a second repository call.
final storageUsedProvider = Provider<int>((ref) {
  final downloads =
      ref.watch(downloadsProvider).value ?? const <DownloadRecord>[];
  return downloads.fold<int>(0, (sum, d) => sum + d.sizeBytes);
});

/// Format bytes for display — used by the Downloads storage bar.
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

/// The ordered page references for a chapter.
///
/// Keyed by a record `(mangaKey, chapterId, quality)` — Dart's record types
/// have structural equality, so two identical requests hit the same cache
/// entry. `.autoDispose` so leaving the Reader frees its memory.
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