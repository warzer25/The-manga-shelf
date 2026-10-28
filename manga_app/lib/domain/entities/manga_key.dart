import 'package:equatable/equatable.dart';

/// Uniquely identifies a manga across all sources.
///
/// The pair [sourceId] + [mangaId] is the key that every other entity,
/// use case, and Riverpod provider relies on. The same manga on two
/// different sources is *two different mangas* — the source matters.
///
/// Why this class exists instead of two loose strings:
///   1. **Compiler safety** — you can't accidentally pass `mangaId` where
///      `sourceId` was expected; the types prevent it.
///   2. **Value equality** — two `MangaKey` instances with the same contents
///      are `==`, which is exactly what Riverpod `family` providers need
///      to cache correctly. Loose strings would silently break caching.
///   3. **Stable storage key** — [storageKey] gives a deterministic string
///      used as Hive keys throughout the app.
class MangaKey extends Equatable {
  const MangaKey({
    required this.sourceId,
    required this.mangaId,
  });

  /// The source this manga belongs to (e.g. "mangadex", "comick").
  final String sourceId;

  /// The source-specific ID. Each source has its own ID space, so the
  /// same manga on two sources will have different [mangaId] values.
  final String mangaId;

  /// Stable string form used as Hive keys and map keys.
  ///
  /// Uses `::` as separator because source IDs never contain it.
  /// Format: `"{sourceId}::{mangaId}"`
  String get storageKey => '$sourceId::$mangaId';

  @override
  List<Object?> get props => [sourceId, mangaId];

  @override
  String toString() => 'MangaKey($sourceId, $mangaId)';
}