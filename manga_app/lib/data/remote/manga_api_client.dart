import 'dart:convert';

import 'package:http/http.dart' as http;

/// HTTP client for the Cloudflare Worker backend.
///
/// Every method returns **raw JSON maps** — no domain entities. Mapping
/// to domain types is [MangaRepositoryImpl]'s job. This separation means
/// if the Worker's response shape changes, only the mapper changes; if the
/// transport changes (e.g., add auth headers), only this file changes.
class MangaApiClient {
  MangaApiClient({
    required this.baseUrl,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  /// Base URL of the deployed Worker.
  /// e.g. `https://worker.warzer97.workers.dev`
  final String baseUrl;
  final http.Client _http;

  static const _timeout = Duration(seconds: 15);

  Future<List<Map<String, dynamic>>> search({
    required String query,
    required String sourceId,
  }) async {
    final uri = Uri.parse('$baseUrl/source/$sourceId/search')
        .replace(queryParameters: {'q': query});
    final json = await _getJson(uri);
    final mangas = json['mangas'];
    if (mangas is! List) {
      throw MangaApiException('Unexpected search response: missing "mangas"');
    }
    return mangas.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> getMangaInfo({
    required String sourceId,
    required String mangaId,
  }) async {
    final uri = Uri.parse('$baseUrl/source/$sourceId/manga/$mangaId');
    final json = await _getJson(uri);
    final manga = json['manga'];
    if (manga is! Map<String, dynamic>) {
      throw MangaApiException('Unexpected manga response: missing "manga"');
    }
    return manga;
  }

  Future<List<Map<String, dynamic>>> getChapterList({
    required String sourceId,
    required String mangaId,
  }) async {
    final uri =
    Uri.parse('$baseUrl/source/$sourceId/manga/$mangaId/chapters');
    final json = await _getJson(uri);
    final chapters = json['chapters'];
    if (chapters is! List) {
      throw MangaApiException(
        'Unexpected chapters response: missing "chapters"',
      );
    }
    return chapters.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> getChapterPages({
    required String sourceId,
    required String chapterId,
    required String quality,
  }) async {
    final uri = Uri.parse(
      '$baseUrl/source/$sourceId/chapter/$chapterId/pages',
    ).replace(queryParameters: {'quality': quality});
    final json = await _getJson(uri);
    final pages = json['pages'];
    if (pages is! List) {
      throw MangaApiException('Unexpected pages response: missing "pages"');
    }
    return pages.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final res = await _http.get(uri).timeout(_timeout);
      if (res.statusCode != 200) {
        throw MangaApiException(
          'HTTP ${res.statusCode} from $uri\n${res.body}',
        );
      }
      return jsonDecode(res.body) as Map<String, dynamic>;
    } on MangaApiException {
      rethrow;
    } catch (e) {
      throw MangaApiException('Request to $uri failed: $e');
    }
  }

  void dispose() => _http.close();
}

class MangaApiException implements Exception {
  MangaApiException(this.message);
  final String message;
  @override
  String toString() => 'MangaApiException: $message';
}