import 'package:equatable/equatable.dart';

/// A *reference* to a single manga page image — never the image bytes.
///
/// The domain deals in references. The bytes are the Data layer's problem:
/// fetched by [DownloadRepository] during download, or streamed by
/// [MangaRepository] during reading.
///
/// Keeping this as a reference (url + index) is what keeps the Domain layer
/// pure — no file handles, no bytes, no network client.
class PageRef extends Equatable {
  const PageRef({
    required this.index,
    required this.url,
    required this.quality,
  });

  /// Zero-based page index. Ordering in the list is the authoritative
  /// reading order; this field is convenient for display ("Page 7 of 20").
  final int index;

  /// Where the image lives. May be an Upstash URL (downloaded) or a
  /// Worker-proxied URL (streamed reading).
  final String url;

  /// "data" (original) or "data-saver" (compressed). Matches the source's
  /// quality selector, so the Reader and the downloader agree.
  final String quality;

  @override
  List<Object?> get props => [index, url, quality];
}