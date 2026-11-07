import 'dart:io';

import '../../domain/entities/manga_key.dart';

/// File system operations for downloaded chapters.
///
/// **Every file-touching operation in the download system lives here.**
/// The repository calls this class; nothing else touches `dart:io`.
///
/// Path layout on disk:
/// ```
/// <root>/
///   <sourceId>/
///     <mangaId>/
///       <chapterId>/
///         page_001.jpg
///         page_002.jpg
///         ...
/// ```
/// Mirrors the `MangaKey` structure, so "where are this chapter's files?"
/// is a pure string computation.
///
/// **Atomic writes:** pages are downloaded to `page_XXX.jpg.part` first,
/// then renamed to the final path on success. Rename is atomic on both
/// Android and iOS, so a crash mid-write never leaves a half-written JPEG
/// that displays as corrupt. Resume logic counts `.jpg` files only — a
/// stray `.part` from a crash is invisible and harmless.
class DownloadFileStore {
  DownloadFileStore({required this.rootDir});

  /// Typically `<app-documents>/downloads`.
  final Directory rootDir;

  /// Directory for a chapter, created if missing.
  Directory chapterDir(MangaKey key, String chapterId) {
    final dir = Directory(
      '${rootDir.path}/${key.sourceId}/${key.mangaId}/$chapterId',
    );
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  /// Final page path (after successful download).
  File pageFile(MangaKey key, String chapterId, int index) {
    return File(
      '${rootDir.path}/${key.sourceId}/${key.mangaId}/$chapterId/'
          'page_${index.toString().padLeft(3, '0')}.jpg',
    );
  }

  /// Staging path — written first, renamed to [pageFile] on success.
  File partFile(MangaKey key, String chapterId, int index) {
    return File(
      '${rootDir.path}/${key.sourceId}/${key.mangaId}/$chapterId/'
          'page_${index.toString().padLeft(3, '0')}.jpg.part',
    );
  }

  /// Number of successfully written pages. Used to resume from where a
  /// previous session left off.
  Future<int> countExistingPages(MangaKey key, String chapterId) async {
    final dir = Directory(
      '${rootDir.path}/${key.sourceId}/${key.mangaId}/$chapterId',
    );
    if (!await dir.exists()) return 0;
    int count = 0;
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.jpg')) {
        count++;
      }
    }
    return count;
  }

  /// Write one page atomically: bytes → `.part` file → rename to `.jpg`.
  Future<void> writePage({
    required MangaKey key,
    required String chapterId,
    required int index,
    required List<int> bytes,
  }) async {
    final part = partFile(key, chapterId, index);
    final finalFile = pageFile(key, chapterId, index);
    await part.writeAsBytes(bytes, flush: true);
    await part.rename(finalFile.path);
  }

  /// All downloaded `.jpg` page files for a chapter, sorted by filename.
  /// Empty list if nothing is downloaded.
  List<File> pageFiles(MangaKey key, String chapterId) {
    final dir = Directory(
      '${rootDir.path}/${key.sourceId}/${key.mangaId}/$chapterId',
    );
    if (!dir.existsSync()) return const [];
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.jpg'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    return files;
  }

  /// Total bytes occupied by a chapter's files (including `.part` strays).
  Future<int> folderSize(MangaKey key, String chapterId) async {
    final dir = Directory(
      '${rootDir.path}/${key.sourceId}/${key.mangaId}/$chapterId',
    );
    if (!await dir.exists()) return 0;
    int total = 0;
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  /// Delete a chapter folder (all pages + any `.part` files).
  Future<void> deleteChapter(MangaKey key, String chapterId) async {
    final dir = Directory(
      '${rootDir.path}/${key.sourceId}/${key.mangaId}/$chapterId',
    );
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}