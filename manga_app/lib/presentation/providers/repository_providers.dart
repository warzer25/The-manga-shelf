import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/fake/fake_download_repository.dart';
import '../../data/fake/fake_library_repository.dart';
import '../../data/fake/fake_manga_repository.dart';
import '../../domain/repositories/download_repository.dart';
import '../../domain/repositories/library_repository.dart';
import '../../domain/repositories/manga_repository.dart';import '../../data/remote/manga_api_client.dart';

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

/// Shared HTTP client for the Worker.
///
/// `MangaRepositoryImpl` gets its client via `main.dart` override, but
/// the Nyaa picker needs direct access. Exposing it here keeps a single
/// instance per app session (same connection pool).
final mangaApiClientProvider = Provider<MangaApiClient>((ref) {
  // Fallback for cases where main.dart didn't override — e.g. tests.
  // In production this is overridden with the real client in main.dart.
  return MangaApiClient(baseUrl: 'https://worker.warzer97.workers.dev');
});

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return FakeLibraryRepository();
});

final downloadRepositoryProvider = Provider<DownloadRepository>((ref) {
  return FakeDownloadRepository();
});