import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/media_models.dart';
import '../models/person_details_models.dart';
import '../models/title_details_models.dart';

class VixoApiException implements Exception {
  const VixoApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'VixoApiException($statusCode): $message';
}

/// Public Vixo API client (zero secrets/tokens stored in the app).
class VixoApiClient {
  VixoApiClient({
    http.Client? httpClient,
    this.baseUrl = defaultBaseUrl,
  }) : _client = httpClient ?? http.Client();

  static const String defaultBaseUrl = 'https://api.vixo.workers.dev';
  static final VixoApiClient instance = VixoApiClient();

  final http.Client _client;
  final String baseUrl;

  Future<HomeFeedData> fetchHome({required String lang}) async {
    final uri = Uri.parse('$baseUrl/v1/home').replace(
      queryParameters: {'lang': lang},
    );

    final response = await _client.get(uri).timeout(
      const Duration(seconds: 12),
    );

    if (response.statusCode != 200) {
      throw VixoApiException(
        'Failed to load home feed',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return HomeFeedData.fromJson(decoded);
  }

  Future<List<MediaCardItem>> searchMedia({
    required String query,
    required String type, // 'movie' | 'tv' | 'multi'
    required String lang,
    int page = 1,
  }) async {
    final uri = Uri.parse('$baseUrl/v1/search').replace(
      queryParameters: {
        'q': query,
        'type': type,
        'lang': lang,
        'page': '$page',
      },
    );

    final response = await _client.get(uri).timeout(
      const Duration(seconds: 12),
    );

    if (response.statusCode != 200) {
      throw VixoApiException(
        'Failed to search media',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final items = decoded['items'] as List<dynamic>? ?? const [];
    return items
        .map((e) => MediaCardItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TitleDetailsData> fetchTitleDetails({
    required String type,
    required int id,
    required String lang,
  }) async {
    final uri = Uri.parse('$baseUrl/v1/title/$type/$id').replace(
      queryParameters: {'lang': lang},
    );

    final response = await _client.get(uri).timeout(
      const Duration(seconds: 12),
    );

    if (response.statusCode != 200) {
      throw VixoApiException(
        'Failed to load title details',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return TitleDetailsData.fromJson(decoded);
  }

  Future<PersonDetailsData> fetchPersonDetails({
    required int id,
    required String lang,
  }) async {
    final uri = Uri.parse('$baseUrl/v1/person/$id').replace(
      queryParameters: {'lang': lang},
    );

    final response = await _client.get(uri).timeout(
      const Duration(seconds: 12),
    );

    if (response.statusCode != 200) {
      throw VixoApiException(
        'Failed to load person details',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return PersonDetailsData.fromJson(decoded);
  }

  /// Fetches direct Kinopoisk HLS (.m3u8) trailers from our own Vixo API.
  Future<List<TitleTrailer>> fetchTrailers({
    required String type,
    required int id,
    String? imdbId,
    String? title,
    int? year,
  }) async {
    final params = <String, String>{};
    if (imdbId != null && imdbId.isNotEmpty) params['imdb_id'] = imdbId;
    if (title != null && title.isNotEmpty) params['title'] = title;
    if (year != null && year > 1900) params['year'] = '$year';

    final uri = Uri.parse('$baseUrl/v1/trailers/$type/$id').replace(
      queryParameters: params.isEmpty ? null : params,
    );

    final response = await _client.get(uri).timeout(
      const Duration(seconds: 10),
    );

    if (response.statusCode != 200) {
      throw VixoApiException(
        'Failed to load trailers',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final items = decoded['trailers'] as List<dynamic>? ?? const [];
    return items
        .map((e) => TitleTrailer.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
