import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/fake/fake_download_repository.dart';
import '../../data/fake/fake_library_repository.dart';
import '../../data/fake/fake_manga_repository.dart';
import '../../domain/repositories/download_repository.dart';
import '../../domain/repositories/library_repository.dart';
import '../../domain/repositories/manga_repository.dart';

/// Repository providers — dependency injection layer.
///
/// These hold no state. They just expose the repository instances to the
/// rest of the graph.
///
/// **Stage 1:** defaults are the fakes.
/// **Stage 3:** libraryRepositoryProvider will be overridden in main() with
///              the real Hive-backed implementation.
/// **Stage 5:** mangaRepositoryProvider will be overridden with the real
///              Worker-backed implementation.
///
/// Use case providers and screens never change — only the override.
final mangaRepositoryProvider = Provider<MangaRepository>((ref) {
  return FakeMangaRepository();
});

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return FakeLibraryRepository();
});

final downloadRepositoryProvider = Provider<DownloadRepository>((ref) {
  return FakeDownloadRepository();
});