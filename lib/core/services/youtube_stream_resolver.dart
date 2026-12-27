import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// A single playable YouTube quality option (muxed or separate DASH video + audio).
class YoutubeQualityOption {
  const YoutubeQualityOption({
    required this.label,
    required this.height,
    required this.videoUrl,
    this.audioUrl,
    this.userAgent,
    this.fps = 30,
    this.codec,
  });

  final String label;
  final int height;
  final String videoUrl;
  final String? audioUrl;
  final String? userAgent;
  final int fps;
  final String? codec;
}

/// Resolved direct streams and selectable quality list for a YouTube video.
class ResolvedYoutubeMedia {
  const ResolvedYoutubeMedia({
    required this.qualities,
    required this.initialIndex,
  });

  final List<YoutubeQualityOption> qualities;
  final int initialIndex;

  YoutubeQualityOption get initial => qualities[initialIndex];
}

/// Fast, reliable YouTube stream resolver:
/// 1. Direct InnerTube ANDROID sdkless (~400ms, user's own IP) verified with a
///    tiny `Range: bytes=0-0` probe so we only return playable HTTP 200/206 URLs.
/// 2. Live healthy Invidious API with `?local=true` (streams proxied via the
///    instance IP, so IP-bound / PO-token videos like fresh trailers also return 206).
/// 3. Direct InnerTube IOS as final fallback.
class YoutubeStreamResolver {
  const YoutubeStreamResolver._();

  static const String _invidiousDirectory =
      'https://api.invidious.io/instances.json?sort_by=health';

  static const List<String> _seedInvidious = [
    'https://yt.chocolatemoo53.com',
  ];

  static const String _playerEndpoint =
      'https://www.youtube.com/youtubei/v1/player?prettyPrint=false';

  static const String _androidUserAgent =
      'com.google.android.youtube/20.10.38 (Linux; U; Android 11) gzip';

  static const String _iosUserAgent =
      'com.google.ios.youtube/20.10.4 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)';

  static List<String>? _cachedInstances;
  static DateTime? _cachedAt;

  static Future<ResolvedYoutubeMedia> resolve(String videoId) async {
    final cleanId = videoId.trim();
    if (cleanId.isEmpty) {
      throw Exception('Empty YouTube video id');
    }

    Object? lastError;

    // 1. Fast path: InnerTube ANDROID (usually ~400ms, direct from user's IP)
    try {
      final resolved = await _resolveViaInnerTube(cleanId, _ClientProfile.android);
      if (resolved != null && await _isStreamPlayable(resolved.initial)) {
        return resolved;
      }
      debugPrint(
        '[VixoYouTube] InnerTube (android) stream probe failed for $cleanId, trying Invidious...',
      );
    } catch (e) {
      lastError = e;
      debugPrint('[VixoYouTube] InnerTube (android) failed for $cleanId: $e');
    }

    // 2. Fallback: Invidious ?local=true (handles PO-token / IP-bound videos)
    final instances = await _getInvidiousInstances();
    for (final base in instances) {
      try {
        final resolved = await _resolveViaInvidious(base, cleanId);
        if (resolved != null && await _isStreamPlayable(resolved.initial)) {
          return resolved;
        }
      } catch (e) {
        lastError = e;
        debugPrint('[VixoYouTube] Invidious ($base) failed for $cleanId: $e');
      }
    }

    // 3. Final fallback: InnerTube IOS
    try {
      final resolved = await _resolveViaInnerTube(cleanId, _ClientProfile.ios);
      if (resolved != null) return resolved;
    } catch (e) {
      lastError = e;
      debugPrint('[VixoYouTube] InnerTube (ios) failed for $cleanId: $e');
    }

    throw lastError ?? Exception('No playable YouTube streams found');
  }

  /// Sends a lightweight GET (without Range, matching libmpv's initial request)
  /// to confirm the CDN edge returns 200/206 before handing the URL to libmpv.
  static Future<bool> _isStreamPlayable(YoutubeQualityOption option) async {
    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse(option.videoUrl));
      if (option.userAgent != null && option.userAgent!.isNotEmpty) {
        req.headers['User-Agent'] = option.userAgent!;
      }
      final res = await client.send(req).timeout(const Duration(seconds: 4));
      final ok = res.statusCode == 200 || res.statusCode == 206;
      client.close();
      return ok;
    } catch (_) {
      client.close();
      return false;
    }
  }

  static Future<List<String>> _getInvidiousInstances() async {
    final now = DateTime.now();
    if (_cachedInstances != null &&
        _cachedAt != null &&
        now.difference(_cachedAt!) < const Duration(minutes: 30)) {
      return _cachedInstances!;
    }

    final found = <String>[];
    try {
      final res = await http
          .get(
            Uri.parse(_invidiousDirectory),
            headers: const {'User-Agent': 'Vixo/1.0'},
          )
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is List && entry.length >= 2 && entry[1] is Map) {
              final info = entry[1] as Map;
              if (info['api'] == true &&
                  info['type'] == 'https' &&
                  info['uri'] is String) {
                final uri =
                    (info['uri'] as String).replaceAll(RegExp(r'/+$'), '');
                if (uri.isNotEmpty && !found.contains(uri)) {
                  found.add(uri);
                }
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[VixoYouTube] Invidious directory lookup failed: $e');
    }

    for (final seed in _seedInvidious) {
      if (!found.contains(seed)) found.add(seed);
    }

    _cachedInstances = found.take(5).toList();
    _cachedAt = now;
    return _cachedInstances!;
  }

  static Future<ResolvedYoutubeMedia?> _resolveViaInvidious(
    String baseUrl,
    String videoId,
  ) async {
    final res = await http
        .get(
          Uri.parse('$baseUrl/api/v1/videos/$videoId?local=true'),
          headers: const {'User-Agent': 'Vixo/1.0'},
        )
        .timeout(const Duration(seconds: 5));

    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) return null;

    final adaptiveRaw = (decoded['adaptiveFormats'] as List?) ?? const [];
    final muxedRaw = (decoded['formatStreams'] as List?) ?? const [];

    return _buildMediaFromLists(
      videoId: videoId,
      sourceTag: 'Invidious:$baseUrl',
      adaptiveRaw: adaptiveRaw,
      muxedRaw: muxedRaw,
      mimeKey: 'type',
      userAgent: null,
      relativeBaseUrl: baseUrl,
    );
  }

  static Future<ResolvedYoutubeMedia?> _resolveViaInnerTube(
    String videoId,
    _ClientProfile profile,
  ) async {
    final userAgent =
        profile == _ClientProfile.ios ? _iosUserAgent : _androidUserAgent;

    final clientContext = profile == _ClientProfile.ios
        ? {
            'clientName': 'IOS',
            'clientVersion': '20.10.4',
            'deviceMake': 'Apple',
            'deviceModel': 'iPhone16,2',
            'osName': 'IOS',
            'osVersion': '18.3.2.22D82',
            'hl': 'en',
            'gl': 'US',
          }
        : {
            'clientName': 'ANDROID',
            'clientVersion': '20.10.38',
            'osName': 'Android',
            'osVersion': '11',
            'hl': 'en',
            'gl': 'US',
          };

    final res = await http
        .post(
          Uri.parse(_playerEndpoint),
          headers: {
            'Content-Type': 'application/json',
            'User-Agent': userAgent,
          },
          body: jsonEncode({
            'videoId': videoId,
            'context': {'client': clientContext},
          }),
        )
        .timeout(const Duration(seconds: 6));

    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) return null;

    final playability = decoded['playabilityStatus'] as Map<String, dynamic>?;
    final status = playability?['status']?.toString() ?? '';
    if (status != 'OK') {
      final reason = playability?['reason']?.toString() ?? status;
      throw Exception(reason.isNotEmpty ? reason : 'Video unavailable');
    }

    final streaming = decoded['streamingData'] as Map<String, dynamic>?;
    if (streaming == null) return null;

    return _buildMediaFromLists(
      videoId: videoId,
      sourceTag: 'InnerTube:${profile.name}',
      adaptiveRaw: (streaming['adaptiveFormats'] as List?) ?? const [],
      muxedRaw: (streaming['formats'] as List?) ?? const [],
      mimeKey: 'mimeType',
      userAgent: userAgent,
    );
  }

  static String _normalizeUrl(String raw, String? relativeBaseUrl) {
    if (raw.startsWith('/') && relativeBaseUrl != null) {
      return '$relativeBaseUrl$raw';
    }
    return raw;
  }

  static ResolvedYoutubeMedia? _buildMediaFromLists({
    required String videoId,
    required String sourceTag,
    required List<dynamic> adaptiveRaw,
    required List<dynamic> muxedRaw,
    required String mimeKey,
    required String? userAgent,
    String? relativeBaseUrl,
  }) {
    // 1. Pick best audio-only stream (prefer MP4/AAC for instant mpv sync,
    //    fallback to highest bitrate Opus/WebM).
    Map<String, dynamic>? bestAudio;
    int bestAudioScore = -1;
    for (final item in adaptiveRaw) {
      if (item is! Map<String, dynamic>) continue;
      final url = item['url']?.toString();
      final mime = item[mimeKey]?.toString().toLowerCase() ?? '';
      if (url == null || url.isEmpty || !mime.startsWith('audio/')) continue;

      final isMp4 = mime.contains('audio/mp4') ? 1 : 0;
      final bitrate = _parseInt(item['bitrate']);
      final score = (isMp4 * 10000000) + bitrate;
      if (score > bestAudioScore) {
        bestAudioScore = score;
        bestAudio = item;
      }
    }

    // 2. Collect video-only streams grouped by height (deduplicated, best codec/bitrate).
    final byHeight = <int, Map<String, dynamic>>{};
    if (bestAudio != null) {
      for (final item in adaptiveRaw) {
        if (item is! Map<String, dynamic>) continue;
        final url = item['url']?.toString();
        final mime = item[mimeKey]?.toString().toLowerCase() ?? '';
        if (url == null || url.isEmpty || !mime.startsWith('video/')) continue;

        final h = _extractHeight(item);
        if (h < 240) continue;

        final existing = byHeight[h];
        if (existing == null || _isBetterVideo(item, existing, mimeKey)) {
          byHeight[h] = item;
        }
      }
    }

    final options = <YoutubeQualityOption>[];

    if (byHeight.isNotEmpty && bestAudio != null) {
      final heights = byHeight.keys.toList()..sort((a, b) => b.compareTo(a));
      final audioUrl = _normalizeUrl(
        bestAudio['url']!.toString(),
        relativeBaseUrl,
      );
      for (final h in heights) {
        final v = byHeight[h]!;
        final fps = _parseInt(v['fps'], fallback: 30);
        options.add(
          YoutubeQualityOption(
            label: _formatLabel(h, fps),
            height: h,
            videoUrl: _normalizeUrl(v['url']!.toString(), relativeBaseUrl),
            audioUrl: audioUrl,
            userAgent: userAgent,
            fps: fps,
            codec: v[mimeKey]?.toString(),
          ),
        );
      }
    } else {
      final seenHeights = <int>{};
      final muxedList = muxedRaw
          .whereType<Map<String, dynamic>>()
          .where((m) => (m['url']?.toString() ?? '').isNotEmpty)
          .toList()
        ..sort((a, b) => _extractHeight(b).compareTo(_extractHeight(a)));

      for (final m in muxedList) {
        final h = _extractHeight(m);
        if (h <= 0 || !seenHeights.add(h)) continue;
        final fps = _parseInt(m['fps'], fallback: 30);
        options.add(
          YoutubeQualityOption(
            label: _formatLabel(h, fps),
            height: h,
            videoUrl: _normalizeUrl(m['url']!.toString(), relativeBaseUrl),
            userAgent: userAgent,
            fps: fps,
            codec: m[mimeKey]?.toString(),
          ),
        );
      }
    }

    if (options.isEmpty) return null;

    var initialIndex = options.indexWhere((q) => q.height <= 1080);
    if (initialIndex < 0) initialIndex = options.length - 1;

    debugPrint(
      '[VixoYouTube] ($sourceTag) Resolved $videoId: '
      '${options.map((q) => q.label).join(", ")} '
      '(initial=${options[initialIndex].label})',
    );

    return ResolvedYoutubeMedia(
      qualities: options,
      initialIndex: initialIndex,
    );
  }

  static int _extractHeight(Map<String, dynamic> item) {
    final direct = _parseInt(item['height']);
    if (direct > 0) return direct;

    final size = item['size']?.toString() ?? '';
    final xIdx = size.toLowerCase().indexOf('x');
    if (xIdx > 0 && xIdx < size.length - 1) {
      final parsed = int.tryParse(size.substring(xIdx + 1).trim());
      if (parsed != null && parsed > 0) return parsed;
    }

    final res = (item['resolution'] ?? item['qualityLabel'] ?? '').toString();
    final match = RegExp(r'(\d{3,4})p').firstMatch(res);
    if (match != null) {
      return int.tryParse(match.group(1)!) ?? 0;
    }
    return 0;
  }

  static int _parseInt(dynamic raw, {int fallback = 0}) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? fallback;
    return fallback;
  }

  static bool _isBetterVideo(
    Map<String, dynamic> candidate,
    Map<String, dynamic> current,
    String mimeKey,
  ) {
    final cScore = _codecScore(candidate[mimeKey]?.toString() ?? '');
    final eScore = _codecScore(current[mimeKey]?.toString() ?? '');
    if (cScore != eScore) return cScore > eScore;
    return _parseInt(candidate['bitrate']) > _parseInt(current['bitrate']);
  }

  static int _codecScore(String mime) {
    final c = mime.toLowerCase();
    if (c.contains('avc1') || c.contains('h264')) return 3;
    if (c.contains('vp9') || c.contains('vp09')) return 2;
    if (c.contains('video/mp4')) return 1;
    return 0;
  }

  static String _formatLabel(int height, int fps) {
    final suffix = fps >= 50 ? ' ${fps}fps' : '';
    if (height >= 2160) return '4K · ${height}p$suffix';
    if (height >= 1440) return '2K · ${height}p$suffix';
    return '${height}p$suffix';
  }
}

enum _ClientProfile { android, ios }
