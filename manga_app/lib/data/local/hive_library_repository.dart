import 'dart:async';

import 'package:hive/hive.dart';

import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/reading_progress.dart';
import '../../domain/repositories/library_repository.dart';
import 'hive_converters.dart';

/// Hive-backed implementation of [LibraryRepository].
///
/// Two boxes are injected at construction:
///   - `favorites` — one entry per favorited manga, keyed by `MangaKey.storageKey`
///   - `progress`  — one entry per manga the user has read, same key shape
///
/// The streams use `async*` so **every new subscriber gets the current
/// state immediately** — then receives subsequent updates. This is what makes
/// the Library and Detail screens render correctly the instant they open,
/// even before any write happens.
///
/// Writes are idempotent: `addFavorite` on an already-favorited manga is a
/// no-op; `removeFavorite` on a non-favorite is a no-op. The design doc called
/// for this — repeated taps don't produce duplicate entries or spurious
/// stream events.
class HiveLibraryRepository implements LibraryRepository {
  HiveLibraryRepository(this._favoritesBox, this._progressBox);

  final Box<dynamic> _favoritesBox;
  final Box<dynamic> _progressBox;

  final _favoritesController =
      StreamController<List<Manga>>.broadcast();
  final _progressController =
      StreamController<List<ReadingProgress>>.broadcast();

  // ═══════════════════════════════════════════════════════════════════
  // Favorites
  // ═══════════════════════════════════════════════════════════════════

  @override
  Future<bool> isFavorite(MangaKey key) async {
    return _favoritesBox.containsKey(key.storageKey);
  }

  @override
  Future<void> addFavorite(Manga manga) async {
    if (_favoritesBox.containsKey(manga.key.storageKey)) return;
    await _favoritesBox.put(
      manga.key.storageKey,
      MangaCodec.encode(manga),
    );
    _emitFavorites();
  }

  @override
  Future<void> removeFavorite(MangaKey key) async {
    if (!_favoritesBox.containsKey(key.storageKey)) return;
    await _favoritesBox.delete(key.storageKey);
    _emitFavorites();
  }

  @override
  Future<List<Manga>> getFavorites() async => _readFavorites();

  @override
  Stream<List<Manga>> watchFavorites() async* {
    yield _readFavorites();
    yield* _favoritesController.stream;
  }

  // ═══════════════════════════════════════════════════════════════════
  // Progress
  // ═══════════════════════════════════════════════════════════════════

  @override
  Future<ReadingProgress?> getProgress(MangaKey key) async {
    final raw = _progressBox.get(key.storageKey);
    if (raw == null) return null;
    return ReadingProgressCodec.decode(raw as Map<dynamic, dynamic>);
  }

  @override
  Future<void> saveProgress(ReadingProgress progress) async {
    await _progressBox.put(
      progress.mangaKey.storageKey,
      ReadingProgressCodec.encode(progress),
    );
    _emitProgress();
  }

  @override
  Future<List<ReadingProgress>> getContinueReading() async =>
      _readProgress();

  @override
  Stream<List<ReadingProgress>> watchContinueReading() async* {
    yield _readProgress();
    yield* _progressController.stream;
  }

  // ═══════════════════════════════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════════════════════════════

  List<Manga> _readFavorites() {
    return _favoritesBox.values
        .map((v) => MangaCodec.decode(v as Map<dynamic, dynamic>))
        .toList(growable: false);
  }

  List<ReadingProgress> _readProgress() {
    final list = _progressBox.values
        .map((v) => ReadingProgressCodec.decode(v as Map<dynamic, dynamic>))
        .toList();
    // Newest first — continue-reading shelf shows the most recent at the start.
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List<ReadingProgress>.unmodifiable(list);
  }

  void _emitFavorites() {
    if (!_favoritesController.isClosed) {
      _favoritesController.add(_readFavorites());
    }
  }

  void _emitProgress() {
    if (!_progressController.isClosed) {
      _progressController.add(_readProgress());
    }
  }

  /// Close the broadcast controllers.
  ///
  /// Not called during normal app lifetime (the repository lives for the
  /// whole session). Provided for tests and for a hypothetical "log out"
  /// scenario where the repository is torn down.
  Future<void> dispose() async {
    await _favoritesController.close();
    await _progressController.close();
  }
}