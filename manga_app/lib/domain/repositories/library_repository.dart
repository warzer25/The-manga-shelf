import '../entities/manga.dart';
import '../entities/manga_key.dart';
import '../entities/reading_progress.dart';

/// Local-only data source for the user's library — favorites and progress.
///
/// Every method here works with **zero network**, backed entirely by Hive.
/// This is the Tier 1 side of the offline story: the Library screen and the
/// continue-reading shelf must render even in airplane mode.
///
/// The Domain layer never knows whether storage is Hive, SQLite, or a cloud
/// DB — only that "favorites persist and can be listed."
abstract class LibraryRepository {
  // ── Favorites ────────────────────────────────────────────────────────────

  /// True if this manga is in the user's favorites.
  Future<bool> isFavorite(MangaKey key);

  /// Add to favorites. Idempotent — adding twice is a no-op.
  Future<void> addFavorite(Manga manga);

  /// Remove from favorites. Does **not** touch downloads or progress —
  /// those are independent user decisions. Idempotent.
  Future<void> removeFavorite(MangaKey key);

  /// All favorites, newest first (by addedAt).
  Future<List<Manga>> getFavorites();

  /// Live stream of favorites — used by the Library screen and by the Detail
  /// screen's star so toggling in one place updates the other instantly.
  Stream<List<Manga>> watchFavorites();

  // ── Reading progress ─────────────────────────────────────────────────────

  /// The last known reading position for a manga, or null if never opened.
  Future<ReadingProgress?> getProgress(MangaKey key);

  /// Save the current position. Writers should debounce (~1s) — the Reader
  /// fires this on every page turn, and Hive writes on every turn are wasteful.
  Future<void> saveProgress(ReadingProgress progress);

  /// The continue-reading shelf: all progress records, most recent first.
  Future<List<ReadingProgress>> getContinueReading();

  /// Live stream of progress records for the shelf.
  Stream<List<ReadingProgress>> watchContinueReading();
}