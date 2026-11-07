import 'dart:async';

import '../../domain/entities/download_record.dart';
import '../../domain/entities/manga_key.dart';
import '../../domain/entities/page_ref.dart';
import '../../domain/repositories/download_repository.dart';

/// In-memory fake for the download subsystem.
///
/// Simulates the queue without touching disk or network. Emits progress
/// events so UI code that watches `watchProgress()` can be tested against a
/// predictable sequence.
class FakeDownloadRepository implements DownloadRepository {
  FakeDownloadRepository({
    List<DownloadRecord>? seedRecords,
  }) : _records = {
    for (final r in seedRecords ?? const <DownloadRecord>[])
      _recordKey(r.mangaKey, r.chapterId): r,
  } {
    _progressController = StreamController<DownloadProgress>.broadcast();
    _recordsController = StreamController<List<DownloadRecord>>.broadcast(
      onListen: () => _recordsController.add(_allRecords()),
    );
  }

  final Map<String, DownloadRecord> _records;

  late final StreamController<DownloadProgress> _progressController;
  late final StreamController<List<DownloadRecord>> _recordsController;

  static String _recordKey(MangaKey k, String chapterId) =>
      '${k.storageKey}::$chapterId';

  @override
  Stream<DownloadProgress> watchProgress() => _progressController.stream;

  @override
  Future<DownloadRecord?> getRecord(
      MangaKey mangaKey,
      String chapterId,
      ) async {
    return _records[_recordKey(mangaKey, chapterId)];
  }

  @override
  Future<List<DownloadRecord>> getAllDownloads() async => _allRecords();

  @override
  Stream<List<DownloadRecord>> watchAllDownloads() =>
      _recordsController.stream;

  @override
  Future<void> enqueue({
    required MangaKey mangaKey,
    required String chapterId,
    required String mangaTitle,
    required String chapterNumber,
    String? chapterTitle,
    required List<PageRef> pages,
  }) async {
    // In the fake, "download" is instant success.
    final record = DownloadRecord(
      mangaKey: mangaKey,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      chapterTitle: chapterTitle,
      mangaTitle: mangaTitle,
      folderPath: '/fake/${mangaKey.storageKey}/$chapterId',
      pageCount: pages.length,
      pagesDone: pages.length,
      status: DownloadStatus.done,
      sizeBytes: pages.length * 100000,
      downloadedAt: DateTime.now(),
    );
    _records[_recordKey(mangaKey, chapterId)] = record;
    _recordsController.add(_allRecords());
    _progressController.add(DownloadProgress(
      mangaKey: mangaKey,
      chapterId: chapterId,
      status: DownloadStatus.done,
      pagesDone: pages.length,
      pagesTotal: pages.length,
    ));
  }

  @override
  Future<void> cancel(MangaKey mangaKey, String chapterId) async {
    _records.remove(_recordKey(mangaKey, chapterId));
    _recordsController.add(_allRecords());
  }

  @override
  Future<void> delete(MangaKey mangaKey, String chapterId) async {
    _records.remove(_recordKey(mangaKey, chapterId));
    _recordsController.add(_allRecords());
  }

  @override
  Future<int> getStorageUsed() async {
    return _records.values.fold<int>(
      0,
          (sum, r) => sum + r.sizeBytes,
    );
  }
  @override
  Future<void> reconcileOnStartup() async {
    // In-memory fake has nothing to reconcile; the real impl will handle
    // the app-restart-mid-download case here.
  }

  List<DownloadRecord> _allRecords() {
    final list = _records.values.toList()
      ..sort((a, b) {
        final at = a.downloadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = b.downloadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bt.compareTo(at);
      });
    return List.unmodifiable(list);
  }
  @override
  Future<List<PageRef>?> getLocalPages(
      MangaKey mangaKey,
      String chapterId,
      ) async {
    // Fake never has real files — always fall through to network.
    return null;
  }
}
