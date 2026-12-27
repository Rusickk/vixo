import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// GitHub repository in `owner/repo` format.
const String kVixoGithubRepo = String.fromEnvironment(
  'VIXO_GITHUB_REPO',
  defaultValue: 'Rusickk/vixo',
);

enum VixoUpdateState {
  upToDate,
  patchAvailable,
  windowsDeltaAvailable,
  restartRequired,
  notConfigured,
  error,
}

class WindowsDeltaFile {
  const WindowsDeltaFile({
    required this.relativePath,
    required this.sha256,
    required this.size,
    required this.downloadUrl,
  });

  final String relativePath;
  final String sha256;
  final int size;
  final String downloadUrl;
}

class VixoUpdateCheckResult {
  const VixoUpdateCheckResult({
    required this.state,
    this.remoteVersion,
    this.deltaFiles = const [],
    this.totalDownloadBytes = 0,
    this.errorMessage,
  });

  final VixoUpdateState state;
  final String? remoteVersion;
  final List<WindowsDeltaFile> deltaFiles;
  final int totalDownloadBytes;
  final String? errorMessage;

  bool get hasActionableUpdate =>
      state == VixoUpdateState.patchAvailable ||
      state == VixoUpdateState.windowsDeltaAvailable ||
      state == VixoUpdateState.restartRequired;
}

/// Unified Shorebird OTA updater for Vixo on BOTH Android and Windows:
/// - Downloads ONLY changed Dart code patches (`stable` / `beta` tracks).
/// - Zero GitHub Releases clutter (Releases only hosts clean APK + Portable Zip).
class VixoUpdater {
  VixoUpdater._();

  static final VixoUpdater instance = VixoUpdater._();

  final ShorebirdUpdater _shorebird = ShorebirdUpdater();

  static const UpdateTrack _track = UpdateTrack.stable;

  /// Formats a sequential build/patch number as `0.001` .. `0.999` .. `1.000`.
  static String formatDisplayVersion(int sequence) {
    final safe = sequence < 1 ? 1 : sequence;
    final major = safe ~/ 1000;
    final minor = (safe % 1000).toString().padLeft(3, '0');
    return '$major.$minor';
  }

  /// Returns formatted app version (`0.001`, `0.002`, ..., `0.999`, `1.000`),
  /// automatically advancing with each installed Shorebird OTA patch.
  Future<String> getVersionLabel({String patchWord = 'patch'}) async {
    try {
      final info = await PackageInfo.fromPlatform();
      final baseSeq = int.tryParse(info.buildNumber) ?? 1;
      int patchNum = 0;
      if (!kIsWeb && _shorebird.isAvailable) {
        try {
          final patch = await _shorebird.readCurrentPatch();
          if (patch != null) {
            patchNum = patch.number;
          }
        } catch (_) {}
      }
      return formatDisplayVersion(baseSeq + patchNum);
    } catch (_) {
      return '0.001';
    }
  }

  /// Checks for an available Shorebird OTA patch on the selected channel
  /// (`stable` for Release, `beta` for Beta) on both Android and Windows.
  Future<VixoUpdateCheckResult> checkForUpdate() async {
    if (kIsWeb || !_shorebird.isAvailable) {
      return const VixoUpdateCheckResult(state: VixoUpdateState.notConfigured);
    }

    try {
      final status = await _shorebird.checkForUpdate(track: _track);
      return switch (status) {
        UpdateStatus.outdated => const VixoUpdateCheckResult(
            state: VixoUpdateState.patchAvailable,
          ),
        UpdateStatus.restartRequired => const VixoUpdateCheckResult(
            state: VixoUpdateState.restartRequired,
          ),
        UpdateStatus.upToDate => const VixoUpdateCheckResult(
            state: VixoUpdateState.upToDate,
          ),
        UpdateStatus.unavailable => const VixoUpdateCheckResult(
            state: VixoUpdateState.notConfigured,
          ),
      };
    } catch (e) {
      debugPrint('[VixoUpdater] Patch check failed: $e');
      return VixoUpdateCheckResult(
        state: VixoUpdateState.error,
        errorMessage: e.toString(),
      );
    }
  }

  /// Downloads the Shorebird OTA patch on Android or Windows.
  Future<void> applyUpdate(
    VixoUpdateCheckResult result, {
    void Function(double progress)? onProgress,
  }) async {
    if (result.state != VixoUpdateState.patchAvailable) return;
    onProgress?.call(0.25);
    await _shorebird.update(track: _track);
    onProgress?.call(1.0);
  }

  /// Restarts Windows automatically (spawns detached relauncher before exiting)
  /// and terminates the Android process cleanly (`exit(0)`) so the Shorebird
  /// engine cold-boots the downloaded patch on next launch (`SystemNavigator.pop`
  /// only backgrounds the Activity without restarting the Dart VM).
  Future<void> exitAppForRestart() async {
    if (kIsWeb) return;
    if (Platform.isWindows) {
      final exePath = Platform.resolvedExecutable.replaceAll("'", "''");
      await Process.start(
        'powershell.exe',
        [
          '-NoProfile',
          '-WindowStyle',
          'Hidden',
          '-Command',
          "Start-Sleep -Milliseconds 600; Start-Process -FilePath '$exePath'",
        ],
        mode: ProcessStartMode.detached,
      );
      exit(0);
    } else if (Platform.isAndroid) {
      exit(0);
    }
  }

  /// Human-readable file size formatter.
  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
