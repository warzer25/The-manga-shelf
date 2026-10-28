import '../entities/reading_progress.dart';
import '../repositories/library_repository.dart';

/// Persist the user's current reading position.
///
/// **Callers must debounce.** The Reader calls this on every page turn; without
/// debouncing, a 20-page chapter does 20 Hive writes. Debounce to ~1 second or
/// flush on chapter exit.
///
/// This use case is the *only* path to writing progress. Any future addition
/// (e.g., syncing progress to a backend, capping to the last N mangas) lives
/// here and nowhere else.
class SaveProgress {
  const SaveProgress(this._libraryRepository);

  final LibraryRepository _libraryRepository;

  Future<void> execute(ReadingProgress progress) {
    return _libraryRepository.saveProgress(progress);
  }
}