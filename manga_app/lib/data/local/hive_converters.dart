import '../../domain/entities/manga.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/reading_progress.dart';
import '../../domain/entities/download_record.dart';
/// Serialization helpers for Hive.
///
/// Hive stores primitives, Maps, Lists, and DateTime natively. Our domain
/// entities are plain Dart classes — these helpers translate them to/from
/// `Map<String, dynamic>` without touching the domain layer.
///
/// **Why a separate file (not methods on the entities):** keeps the domain
/// layer pure — no Hive imports in `manga.dart` or `reading_progress.dart`.
/// If we swap Hive for sqflite later, only this file changes.
///
/// **Why a codec class, not extensions:** decode needs to construct a new
/// entity — that's an explicit static factory. Codec class groups encode
/// and decode together, and makes the intent obvious at the call site:
/// `MangaCodec.encode(manga)` / `MangaCodec.decode(map)`.
class MangaCodec {
  MangaCodec._(); // not instantiable

  static Map<String, dynamic> encode(Manga m) {
    return <String, dynamic>{
      'sourceId': m.key.sourceId,
      'mangaId': m.key.mangaId,
      'title': m.title,
      'coverUrl': m.coverUrl,
      'author': m.author,
      'status': m.status,
      'description': m.description,
    };
  }

  static Manga decode(Map<dynamic, dynamic> map) {
    return Manga(
      key: MangaKey(
        sourceId: map['sourceId'] as String,
        mangaId: map['mangaId'] as String,
      ),
      title: map['title'] as String,
      coverUrl: map['coverUrl'] as String,
      author: map['author'] as String?,
      status: map['status'] as String?,
      description: map['description'] as String?,
    );
  }
}

class ReadingProgressCodec {
  ReadingProgressCodec._();

  static Map<String, dynamic> encode(ReadingProgress p) {
    return <String, dynamic>{
      'sourceId': p.mangaKey.sourceId,
      'mangaId': p.mangaKey.mangaId,
      'chapterId': p.chapterId,
      'chapterNumber': p.chapterNumber,
      'chapterTitle': p.chapterTitle,
      'pageIndex': p.pageIndex,
      'pageCount': p.pageCount,
      'mangaTitle': p.mangaTitle,
      'coverUrl': p.coverUrl,
      // Hive supports DateTime natively — no conversion needed.
      'updatedAt': p.updatedAt,
    };
  }

  static ReadingProgress decode(Map<dynamic, dynamic> map) {
    return ReadingProgress(
      mangaKey: MangaKey(
        sourceId: map['sourceId'] as String,
        mangaId: map['mangaId'] as String,
      ),
      chapterId: map['chapterId'] as String,
      chapterNumber: map['chapterNumber'] as String,
      chapterTitle: map['chapterTitle'] as String?,
      pageIndex: map['pageIndex'] as int,
      pageCount: map['pageCount'] as int,
      mangaTitle: map['mangaTitle'] as String,
      coverUrl: map['coverUrl'] as String,
      updatedAt: map['updatedAt'] as DateTime,
    );
  }

}
class DownloadRecordCodec {
  DownloadRecordCodec._();

  static Map<String, dynamic> encode(DownloadRecord r) {
    return <String, dynamic>{
      'sourceId': r.mangaKey.sourceId,
      'mangaId': r.mangaKey.mangaId,
      'chapterId': r.chapterId,
      'chapterNumber': r.chapterNumber,
      'chapterTitle': r.chapterTitle,
      'mangaTitle': r.mangaTitle,
      'folderPath': r.folderPath,
      'pageCount': r.pageCount,
      'pagesDone': r.pagesDone,
      'status': r.status.name,
      'sizeBytes': r.sizeBytes,
      'downloadedAt': r.downloadedAt,
      'error': r.error,
    };
  }

  static DownloadRecord decode(Map<dynamic, dynamic> map) {
    return DownloadRecord(
      mangaKey: MangaKey(
        sourceId: map['sourceId'] as String,
        mangaId: map['mangaId'] as String,
      ),
      chapterId: map['chapterId'] as String,
      chapterNumber: map['chapterNumber'] as String,
      chapterTitle: map['chapterTitle'] as String?,
      mangaTitle: map['mangaTitle'] as String,
      folderPath: map['folderPath'] as String,
      pageCount: map['pageCount'] as int,
      pagesDone: map['pagesDone'] as int,
      status: DownloadStatus.values.firstWhere(
            (s) => s.name == map['status'],
        orElse: () => DownloadStatus.queued,
      ),
      sizeBytes: map['sizeBytes'] as int,
      downloadedAt: map['downloadedAt'] as DateTime?,
      error: map['error'] as String?,
    );
  }
}