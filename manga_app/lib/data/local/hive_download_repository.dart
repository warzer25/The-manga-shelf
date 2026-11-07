import 'dart:async';
import 'dart:collection';

import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;

import '../../domain/entities/download_record.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/page_ref.dart';
import '../../domain/repositories/download_repository.dart';
import 'download_file_store.dart';
import 'hive_converters.dart';

/// Real implementation of [DownloadRepository], backed by Hive + the file
/// system + HTTP.
///
/// **Queue architecture:** [enqueue] adds an item to an in-memory FIFO queue
/// and kicks off a sequential processor (one download at a time). Sequential
/// is intentional — simpler, gentler on the Worker proxy, easier to resume.
/// Parallel downloads can be added later behind the same interface.
///
/// **Resume:** for each page, we check if `page_XXX.jpg` already exists on
/// disk. If yes, skip. This handles both "resumed from pause" and "app
/// crashed mid-download" identically.
///
/// **Atomic writes:** every page is written as `page_XXX.jpg.part`, then
/// renamed. A crash mid-write leaves a `.part` (invisible to resume logic),
/// never a half-JPEG.
///
/// **Cancellation:** the record's [DownloadStatus] is the source of truth.
/// [cancel] flips it to `paused`; the in-flight loop checks the record
/// before each page and returns if the status changed.
class HiveDownloadRepository implements DownloadRepository {
  HiveDownloadRepository(
      this._recordsBox,
      this._fileStore, {
        http.Client? httpClient,
      }) : _http = httpClient ?? http.Client();

  final Box<dynamic> _recordsBox;
  final DownloadFileStore _fileStore;
  final http.Client _http;

  final _progressController =
  StreamController<DownloadProgress>.broadcast();
  final _recordsController =
  StreamController<List<DownloadRecord>>.broadcast();

  final Queue<_QueueItem> _queue = Queue();
  bool _processing = false;

  static const _httpTimeout = Duration(seconds: 30);

  // ═══════════════════════════════════════════════════════════════
  // Public interface
  // ═══════════════════════════════════════════════════════════════

  @override
  Stream<DownloadProgress> watchProgress() => _progressController.stream;

  @override
  Future<DownloadRecord?> getRecord(
      MangaKey mangaKey,
      String chapterId,
      ) async {
    final raw = _recordsBox.get(_recordKey(mangaKey, chapterId));
    if (raw == null) return null;
    return DownloadRecordCodec.decode(raw as Map<dynamic, dynamic>);
  }
  @override
  Future<List<PageRef>?> getLocalPages(
      MangaKey mangaKey,
      String chapterId,
      ) async {
    final record = await getRecord(mangaKey, chapterId);
    if (record == null || record.status != DownloadStatus.done) return null;
    final files = _fileStore.pageFiles(mangaKey, chapterId);
    if (files.isEmpty) return null;
    return List<PageRef>.generate(
      files.length,
          (i) => PageRef(
        index: i,
        url: 'file://${files[i].path}',
        quality: 'local',
      ),
      growable: false,
    );
  }
  @override
  Future<List<DownloadRecord>> getAllDownloads() async => _readAll();

  @override
  Stream<List<DownloadRecord>> watchAllDownloads() async* {
    yield _readAll();
    yield* _recordsController.stream;
  }

  @override
  Future<void> enqueue({
    required MangaKey mangaKey,
    required String chapterId,
    required String mangaTitle,
    required String chapterNumber,
    String? chapterTitle,
    required List<PageRef> pages,
  }) async {
    final existing = await getRecord(mangaKey, chapterId);

    // Already complete → no-op.
    if (existing != null && existing.status == DownloadStatus.done) return;

    // Already queued/downloading → no-op.
    if (existing != null &&
        (existing.status == DownloadStatus.queued ||
            existing.status == DownloadStatus.downloading)) {
      return;
    }

    // Build (or rebuild) the record.
    final record = existing == null
        ? DownloadRecord(
      mangaKey: mangaKey,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      chapterTitle: chapterTitle,
      mangaTitle: mangaTitle,
      folderPath: _fileStore
          .chapterDir(mangaKey, chapterId)
          .path,
      pageCount: pages.length,
      pagesDone: 0,
      status: DownloadStatus.queued,
      sizeBytes: 0,
    )
        : existing.copyWith(
      status: DownloadStatus.queued,
      clearError: true,
    );

    await _putRecord(record);
    _emitProgress(record);

    _queue.add(_QueueItem(
      mangaKey: mangaKey,
      chapterId: chapterId,
      pages: pages,
    ));
    unawaited(_processQueue());
  }

  @override
  Future<void> cancel(MangaKey mangaKey, String chapterId) async {
    _queue.removeWhere(
          (i) => i.mangaKey == mangaKey && i.chapterId == chapterId,
    );
    final record = await getRecord(mangaKey, chapterId);
    if (record == null) return;
    if (record.status == DownloadStatus.done) return;
    final paused = record.copyWith(status: DownloadStatus.paused);
    await _putRecord(paused);
    _emitProgress(paused);
  }

  @override
  Future<void> delete(MangaKey mangaKey, String chapterId) async {
    // Cancel if in-flight, so the loop stops writing.
    _queue.removeWhere(
          (i) => i.mangaKey == mangaKey && i.chapterId == chapterId,
    );
    // Delete record first, then files — so the download loop sees the
    // record is gone and stops.
    await _recordsBox.delete(_recordKey(mangaKey, chapterId));
    await _fileStore.deleteChapter(mangaKey, chapterId);
    _emitRecords();
  }

  @override
  Future<int> getStorageUsed() async {
    int total = 0;
    for (final raw in _recordsBox.values) {
      final r = DownloadRecordCodec.decode(raw as Map<dynamic, dynamic>);
      total += r.sizeBytes;
    }
    return total;
  }

  @override
  Future<void> reconcileOnStartup() async {
    for (final key in _recordsBox.keys.toList()) {
      final raw = _recordsBox.get(key);
      if (raw == null) continue;
      final record =
      DownloadRecordCodec.decode(raw as Map<dynamic, dynamic>);
      if (record.status == DownloadStatus.downloading ||
          record.status == DownloadStatus.queued) {
        final paused = record.copyWith(
          status: DownloadStatus.paused,
          error: 'Interrupted — tap to resume',
        );
        await _putRecord(paused);
      }
    }
  }

  Future<void> dispose() async {
    await _progressController.close();
    await _recordsController.close();
    _http.close();
  }

  // ═══════════════════════════════════════════════════════════════
  // Queue processor
  // ═══════════════════════════════════════════════════════════════

  Future<void> _processQueue() async {
    if (_processing) return;
    _processing = true;
    try {
      while (_queue.isNotEmpty) {
        final item = _queue.removeFirst();
        try {
          await _downloadChapter(item);
        } catch (e) {
          // Safety net — _downloadChapter already handles its own errors.
          // If something escaped, mark the chapter failed and continue.
          final record = await getRecord(item.mangaKey, item.chapterId);
          if (record != null) {
            final failed = record.copyWith(
              status: DownloadStatus.failed,
              error: e.toString(),
            );
            await _putRecord(failed);
            _emitProgress(failed);
          }
        }
      }
    } finally {
      _processing = false;
    }
  }

  Future<void> _downloadChapter(_QueueItem item) async {
    DownloadRecord? record =
    await getRecord(item.mangaKey, item.chapterId);
    if (record == null) return;

    // Mark downloading.
    record = record.copyWith(
      status: DownloadStatus.downloading,
      clearError: true,
    );
    await _putRecord(record);
    _emitProgress(record);

    for (int i = 0; i < item.pages.length; i++) {
      // Cancellation / deletion check before each page.
      final current = await getRecord(item.mangaKey, item.chapterId);
      if (current == null) return; // deleted mid-download
      if (current.status != DownloadStatus.downloading) return; // paused

      // Resume check — skip pages already on disk.
      if (_fileStore
          .pageFile(item.mangaKey, item.chapterId, i)
          .existsSync()) {
        continue;
      }

      try {
        final page = item.pages[i];
        final res = await _http
            .get(Uri.parse(page.url))
            .timeout(_httpTimeout);
        if (res.statusCode != 200) {
          throw Exception('HTTP ${res.statusCode}');
        }
        final bytes = res.bodyBytes;

        await _fileStore.writePage(
          key: item.mangaKey,
          chapterId: item.chapterId,
          index: i,
          bytes: bytes,
        );

        // Re-read to confirm record still exists (delete race).
        final after = await getRecord(item.mangaKey, item.chapterId);
        if (after == null || after.status != DownloadStatus.downloading) {
          return;
        }

        record = record!.copyWith(
          pagesDone: i + 1,
          sizeBytes: record.sizeBytes + bytes.length,
        );
        await _putRecord(record);
        _emitProgress(record);
      } catch (e) {
        final failed = record!.copyWith(
          status: DownloadStatus.failed,
          error: e.toString(),
        );
        await _putRecord(failed);
        _emitProgress(failed);
        return;
      }
    }

    // Complete — recompute size from disk for accuracy after resume.
    final accurateSize =
    await _fileStore.folderSize(item.mangaKey, item.chapterId);
    final done = record!.copyWith(
      status: DownloadStatus.done,
      pagesDone: item.pages.length,
      sizeBytes: accurateSize,
      downloadedAt: DateTime.now(),
      clearError: true,
    );
    await _putRecord(done);
    _emitProgress(done);
  }

  // ═══════════════════════════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════════════════════════

  static String _recordKey(MangaKey key, String chapterId) =>
      '${key.storageKey}::$chapterId';

  Future<void> _putRecord(DownloadRecord record) async {
    await _recordsBox.put(
      _recordKey(record.mangaKey, record.chapterId),
      DownloadRecordCodec.encode(record),
    );
    _emitRecords();
  }

  void _emitRecords() {
    if (!_recordsController.isClosed) {
      _recordsController.add(_readAll());
    }
  }

  void _emitProgress(DownloadRecord record) {
    if (_progressController.isClosed) return;
    _progressController.add(DownloadProgress(
      mangaKey: record.mangaKey,
      chapterId: record.chapterId,
      status: record.status,
      pagesDone: record.pagesDone,
      pagesTotal: record.pageCount,
      error: record.error,
    ));
  }

  List<DownloadRecord> _readAll() {
    final list = _recordsBox.values
        .map((raw) =>
        DownloadRecordCodec.decode(raw as Map<dynamic, dynamic>))
        .toList();
    list.sort((a, b) {
      final at = a.downloadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = b.downloadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bt.compareTo(at);
    });
    return List.unmodifiable(list);
  }
}

class _QueueItem {
  const _QueueItem({
    required this.mangaKey,
    required this.chapterId,
    required this.pages,
  });

  final MangaKey mangaKey;
  final String chapterId;
  final List<PageRef> pages;
}