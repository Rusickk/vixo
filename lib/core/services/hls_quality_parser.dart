import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'youtube_stream_resolver.dart';

/// Fast HLS master playlist parser:
/// - Deduplicates redundant CDN variants (e.g. Yandex `master.m3u8` has 50+
///   `redundant=1..N` entries which stall FFmpeg/libmpv's HLS demuxer).
/// - Extracts clean per-resolution variant `.m3u8` URLs (`1080p`, `720p`, etc.)
///   so `libmpv` opens a single variant playlist in <300ms and our Quality
///   picker shows each resolution once.
class HlsQualityParser {
  const HlsQualityParser._();

  static final RegExp _resRegex = RegExp(r'RESOLUTION=(\d+)x(\d+)');
  static final RegExp _bwRegex = RegExp(r'BANDWIDTH=(\d+)');
  static final RegExp _fpsRegex = RegExp(r'FRAME-RATE=([\d.]+)');

  /// Returns `null` if [url] is already a media playlist (not a master playlist)
  /// or if parsing fails (caller falls back to opening [url] directly).
  static Future<ResolvedYoutubeMedia?> tryParseMaster(String url) async {
    if (!url.toLowerCase().contains('.m3u8')) return null;

    try {
      final masterUri = Uri.parse(url);
      final res = await http
          .get(
            masterUri,
            headers: const {
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
              'Referer': 'https://www.kinopoisk.ru/',
            },
          )
          .timeout(const Duration(seconds: 6));

      if (res.statusCode != 200) return null;
      final body = res.body;
      if (!body.contains('#EXT-X-STREAM-INF')) return null;

      final lines = body.split(RegExp(r'\r?\n'));
      final byHeight = <int, _HlsVariant>{};

      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].trim();
        if (!line.startsWith('#EXT-X-STREAM-INF:')) continue;

        // Find next non-empty, non-comment URI line
        String? uriLine;
        for (var j = i + 1; j < lines.length; j++) {
          final candidate = lines[j].trim();
          if (candidate.isEmpty) continue;
          if (candidate.startsWith('#')) continue;
          uriLine = candidate;
          i = j;
          break;
        }
        if (uriLine == null || uriLine.isEmpty) continue;

        // Skip redundant backup entries when we already have the primary
        final isRedundant = uriLine.contains('redundant=');
        final resMatch = _resRegex.firstMatch(line);
        final height =
            resMatch != null ? (int.tryParse(resMatch.group(2)!) ?? 0) : 0;
        if (height <= 0) continue;

        final bwMatch = _bwRegex.firstMatch(line);
        final bandwidth =
            bwMatch != null ? (int.tryParse(bwMatch.group(1)!) ?? 0) : 0;

        final fpsMatch = _fpsRegex.firstMatch(line);
        final fps = fpsMatch != null
            ? (double.tryParse(fpsMatch.group(1)!)?.round() ?? 24)
            : 24;

        final resolvedUrl = masterUri.resolve(uriLine).toString();
        final existing = byHeight[height];
        if (existing == null ||
            (existing.isRedundant && !isRedundant) ||
            (existing.isRedundant == isRedundant &&
                bandwidth > existing.bandwidth)) {
          byHeight[height] = _HlsVariant(
            height: height,
            bandwidth: bandwidth,
            fps: fps,
            url: resolvedUrl,
            isRedundant: isRedundant,
          );
        }
      }

      if (byHeight.isEmpty) return null;

      final heights = byHeight.keys.toList()..sort((a, b) => b.compareTo(a));
      final options = <YoutubeQualityOption>[];
      for (final h in heights) {
        final v = byHeight[h]!;
        final suffix = v.fps >= 50 ? ' ${v.fps}fps' : '';
        final label = h >= 2160
            ? '4K · ${h}p$suffix'
            : h >= 1440
                ? '2K · ${h}p$suffix'
                : '${h}p$suffix';
        options.add(
          YoutubeQualityOption(
            label: label,
            height: h,
            videoUrl: v.url,
            fps: v.fps,
          ),
        );
      }

      debugPrint(
        '[VixoHLS] Parsed master playlist: '
        '${options.map((q) => q.label).join(", ")}',
      );

      return ResolvedYoutubeMedia(qualities: options, initialIndex: 0);
    } catch (e) {
      debugPrint('[VixoHLS] Master parse skipped: $e');
      return null;
    }
  }
}

class _HlsVariant {
  const _HlsVariant({
    required this.height,
    required this.bandwidth,
    required this.fps,
    required this.url,
    required this.isRedundant,
  });

  final int height;
  final int bandwidth;
  final int fps;
  final String url;
  final bool isRedundant;
}
