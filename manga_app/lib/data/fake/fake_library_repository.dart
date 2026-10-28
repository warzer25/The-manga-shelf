import 'dart:async';

import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/reading_progress.dart';
import '../../domain/repositories/library_repository.dart';

/// In-memory fake for favorites and progress.
///
/// Uses broadcast StreamControllers so UI code that watches the favorites
/// stream works identically against the fake and (in Stage 3) against real
/// Hive. The fake is what widget tests use to simulate "user toggles star"
/// without ever touching disk.
class FakeLibraryRepository implements LibraryRepository {
  FakeLibraryRepository({
    List<Manga>? seedFavorites,
    List<ReadingProgress>? seedProgress,
  })  : _favorites = [...?seedFavorites],
        _progress = {
          for (final p in seedProgress ?? const <ReadingProgress>[])
            p.mangaKey: p,
        } {
    _favoritesController = StreamController<List<Manga>>.broadcast(
      onListen: () => _favoritesController.add(List.unmodifiable(_favorites)),
    );
    _progressController = StreamController<List<ReadingProgress>>.broadcast(
      onListen: () => _progressController.add(_progressList()),
    );
  }

  final List<Manga> _favorites;
  final Map<MangaKey, ReadingProgress> _progress;

  late final StreamController<List<Manga>> _favoritesController;
  late final StreamController<List<ReadingProgress>> _progressController;

  @override
  Future<bool> isFavorite(MangaKey key) async {
    return _favorites.any((m) => m.key == key);
  }

  @override
  Future<void> addFavorite(Manga manga) async {
    if (_favorites.any((m) => m.key == manga.key)) return;
    _favorites.add(manga);
    _favoritesController.add(List.unmodifiable(_favorites));
  }

  @override
  Future<void> removeFavorite(MangaKey key) async {
    final before = _favorites.length;
    _favorites.removeWhere((m) => m.key == key);
    if (_favorites.length != before) {
      _favoritesController.add(List.unmodifiable(_favorites));
    }
  }

  @override
  Future<List<Manga>> getFavorites() async =>
      List.unmodifiable(_favorites);

  @override
  Stream<List<Manga>> watchFavorites() => _favoritesController.stream;

  @override
  Future<ReadingProgress?> getProgress(MangaKey key) async =>
      _progress[key];

  @override
  Future<void> saveProgress(ReadingProgress progress) async {
    _progress[progress.mangaKey] = progress;
    _progressController.add(_progressList());
  }

  @override
  Future<List<ReadingProgress>> getContinueReading() async =>
      _progressList();

  @override
  Stream<List<ReadingProgress>> watchContinueReading() =>
      _progressController.stream;

  List<ReadingProgress> _progressList() {
    final list = _progress.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List.unmodifiable(list);
  }
}