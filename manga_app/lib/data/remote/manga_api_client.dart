import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../domain/entities/app_failure.dart';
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
      throw const UnknownFailure('Unexpected search response: missing "mangas"');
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
      throw const UnknownFailure('Unexpected manga response: missing "manga"');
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
      throw const UnknownFailure('Unexpected chapters response: missing "chapters"');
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
      throw const UnknownFailure('Unexpected pages response: missing "pages"');
    }
    return pages.cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final res = await _http.get(uri).timeout(_timeout);
      final code = res.statusCode;

      if (code == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      throw _failureFromStatus(code, uri, res.body);
    } on AppFailure {
      rethrow;
    } on TimeoutException {
      throw TimeoutFailure('GET $uri timed out after ${_timeout.inSeconds}s');
    } on SocketException catch (e) {
      throw OfflineFailure('GET $uri failed (socket): ${e.message}');
    } catch (e) {
      // http.Client wraps some SocketExceptions in ClientException
      final msg = e.toString();
      if (msg.contains('SocketException') ||
          msg.contains('Failed host lookup') ||
          msg.contains('Connection refused') ||
          msg.contains('Network is unreachable')) {
        throw OfflineFailure('GET $uri failed (network): $msg');
      }
      throw UnknownFailure('GET $uri failed: $msg');
    }
  }

  AppFailure _failureFromStatus(int code, Uri uri, String body) {
    final detail = 'HTTP $code from $uri: $body';
    if (code == 429) return RateLimitFailure(detail);
    if (code == 404) return NotFoundFailure(detail);
    if (code >= 500) return ServerFailure(detail);
    return BadRequestFailure(detail);
  }

  void dispose() => _http.close();
}