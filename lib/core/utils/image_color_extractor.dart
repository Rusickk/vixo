import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/media_models.dart';
import '../settings/vixo_settings.dart';

/// Fast, zero-dependency dominant ambient color extractor for hero backdrops.
/// Decodes a tiny 24×14 thumbnail via Flutter's image cache and computes a
/// saturation-weighted average color suitable for subtle AMOLED ambient glows.
abstract final class ImageColorExtractor {
  static final Map<String, Color> _cache = {};

  /// Extracts (or returns cached) dominant ambient color for [image].
  static Future<Color?> extract(ImagePair? image) async {
    if (image == null) return null;

    final useProxy = VixoSettings.instance.useImageProxy;
    final primaryUrl = image.primary(useProxy: useProxy);
    final fallbackUrl = image.fallback(useProxy: useProxy);

    if (primaryUrl.isNotEmpty) {
      final cached = _cache[primaryUrl];
      if (cached != null) return cached;
      final color = await _extractFromUrl(primaryUrl);
      if (color != null) {
        _cache[primaryUrl] = color;
        return color;
      }
    }

    if (fallbackUrl.isNotEmpty) {
      final cached = _cache[fallbackUrl];
      if (cached != null) return cached;
      final color = await _extractFromUrl(fallbackUrl);
      if (color != null) {
        _cache[fallbackUrl] = color;
        return color;
      }
    }

    return null;
  }

  static Future<Color?> _extractFromUrl(String url) async {
    final provider = ResizeImage(
      NetworkImage(url),
      width: 24,
      height: 14,
      allowUpscaling: false,
    );

    final completer = Completer<ui.Image?>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;

    listener = ImageStreamListener(
      (ImageInfo info, bool _) {
        stream.removeListener(listener);
        if (!completer.isCompleted) {
          completer.complete(info.image.clone());
        }
        info.dispose();
      },
      onError: (Object _, StackTrace? _) {
        stream.removeListener(listener);
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      },
    );

    stream.addListener(listener);

    ui.Image? image;
    try {
      image = await completer.future.timeout(
        const Duration(seconds: 6),
        onTimeout: () {
          stream.removeListener(listener);
          return null;
        },
      );
      if (image == null) return null;

      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) return null;

      return _computeDominantColor(byteData.buffer.asUint8List());
    } catch (_) {
      return null;
    } finally {
      image?.dispose();
    }
  }

  static Color? _computeDominantColor(List<int> rgba) {
    if (rgba.length < 4) return null;

    double rSum = 0;
    double gSum = 0;
    double bSum = 0;
    double totalWeight = 0;

    for (var i = 0; i + 3 < rgba.length; i += 4) {
      final a = rgba[i + 3];
      if (a < 128) continue;

      final r = rgba[i];
      final g = rgba[i + 1];
      final b = rgba[i + 2];

      final hsl = HSLColor.fromColor(Color.fromARGB(255, r, g, b));

      // Skip near-pure-black or near-pure-white pixels unless everything is monochrome.
      final midLightnessScore = (1.0 - (hsl.lightness - 0.5).abs() * 1.8)
          .clamp(0.05, 1.0);
      final satScore = 0.12 + hsl.saturation * 2.2;
      final weight = satScore * midLightnessScore;

      rSum += r * weight;
      gSum += g * weight;
      bSum += b * weight;
      totalWeight += weight;
    }

    if (totalWeight <= 0) return null;

    final avg = Color.fromARGB(
      255,
      (rSum / totalWeight).round().clamp(0, 255),
      (gSum / totalWeight).round().clamp(0, 255),
      (bSum / totalWeight).round().clamp(0, 255),
    );

    // Normalize into a refined AMOLED ambient glow range (never neon, never washed out).
    final hsl = HSLColor.fromColor(avg);
    final tuned = hsl
        .withSaturation(hsl.saturation.clamp(0.22, 0.72))
        .withLightness(hsl.lightness.clamp(0.32, 0.50));
    return tuned.toColor();
  }
}
