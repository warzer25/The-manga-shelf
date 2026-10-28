import '../entities/manga.dart';
import '../repositories/library_repository.dart';

/// Flip the favorite state for a manga.
///
/// Always takes the full [Manga] — not just the key — because adding to
/// favorites needs the denormalized title + coverUrl (so the Library screen
/// renders offline without any fetch). The caller (Detail screen) already has
/// the Manga object, so this costs nothing extra.
///
/// Returns the **new** state: true if now favorited, false if unfavorited.
/// The UI uses this to confirm the toggle before the stream event arrives.
class ToggleFavorite {
  const ToggleFavorite(this._libraryRepository);

  final LibraryRepository _libraryRepository;

  Future<bool> execute(Manga manga) async {
    final currentlyFavorite =
    await _libraryRepository.isFavorite(manga.key);

    if (currentlyFavorite) {
      await _libraryRepository.removeFavorite(manga.key);
      return false;
    } else {
      await _libraryRepository.addFavorite(manga);
      return true;
    }
  }
}