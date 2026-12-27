import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

import '../settings/vixo_settings.dart';

/// GitHub repository in `owner/repo` format used for Windows delta updates
/// (and fallback release checks). Can be overridden at build time via
/// `--dart-define=VIXO_GITHUB_REPO=owner/repo`.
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

/// Cross-platform OTA & Delta updater for Vixo:
/// - **Android:** Shorebird binary Dart patches (`stable` / `beta` tracks).
/// - **Windows:** Per-file SHA-256 delta updates from GitHub Releases
///   (`win-release` / `win-beta` tags), downloading only modified files.
class VixoUpdater {
  VixoUpdater._();

  static final VixoUpdater instance = VixoUpdater._();

  final ShorebirdUpdater _shorebird = ShorebirdUpdater();

  UpdateTrack get _androidTrack => VixoSettings.instance.isBetaChannel
      ? UpdateTrack.beta
      : UpdateTrack.stable;

  String get _windowsTag =>
      VixoSettings.instance.isBetaChannel ? 'win-beta' : 'win-release';

  /// Returns formatted app version, e.g. `1.0.0` or `1.0.0 (patch #3)`.
  Future<String> getVersionLabel({String patchWord = 'patch'}) async {
    try {
      final info = await PackageInfo.fromPlatform();
      final base = info.version;
      if (!kIsWeb && Platform.isAndroid && _shorebird.isAvailable) {
        try {
          final patch = await _shorebird.readCurrentPatch();
          if (patch != null) {
            return '$base ($patchWord #${patch.number})';
          }
        } catch (_) {}
      }
      return base;
    } catch (_) {
      return '1.0.0';
    }
  }

  /// Checks for an available update on the currently selected channel.
  Future<VixoUpdateCheckResult> checkForUpdate() async {
    if (kIsWeb) {
      return const VixoUpdateCheckResult(state: VixoUpdateState.notConfigured);
    }

    if (Platform.isAndroid) {
      return _checkAndroidPatch();
    }

    if (Platform.isWindows) {
      return _checkWindowsDelta();
    }

    return const VixoUpdateCheckResult(state: VixoUpdateState.notConfigured);
  }

  Future<VixoUpdateCheckResult> _checkAndroidPatch() async {
    if (!_shorebird.isAvailable) {
      return const VixoUpdateCheckResult(state: VixoUpdateState.notConfigured);
    }
    try {
      final status = await _shorebird.checkForUpdate(track: _androidTrack);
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
      debugPrint('[VixoUpdater] Android check failed: $e');
      return VixoUpdateCheckResult(
        state: VixoUpdateState.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<VixoUpdateCheckResult> _checkWindowsDelta() async {
    if (kVixoGithubRepo.isEmpty) {
      return const VixoUpdateCheckResult(state: VixoUpdateState.notConfigured);
    }

    final tag = _windowsTag;
    final ts = DateTime.now().millisecondsSinceEpoch;
    final manifestUrl = Uri.parse(
      'https://github.com/$kVixoGithubRepo/releases/download/$tag/manifest.json?t=$ts',
    );

    try {
      final resp = await http
          .get(manifestUrl, headers: const {'User-Agent': 'Vixo-Updater/1.0'})
          .timeout(const Duration(seconds: 15));

      if (resp.statusCode == 404) {
        return const VixoUpdateCheckResult(state: VixoUpdateState.upToDate);
      }
      if (resp.statusCode != 200) {
        return VixoUpdateCheckResult(
          state: VixoUpdateState.error,
          errorMessage: 'HTTP ${resp.statusCode}',
        );
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final remoteVersion = data['version'] as String?;
      final filesList = (data['files'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>();

      final appDir = File(Platform.resolvedExecutable).parent.path;
      final deltaFiles = <WindowsDeltaFile>[];
      int totalBytes = 0;

      for (final entry in filesList) {
        final relPath = (entry['path'] as String? ?? '').replaceAll('\\', '/');
        final expectedHash = (entry['sha256'] as String? ?? '').toLowerCase();
        final size = (entry['size'] as num?)?.toInt() ?? 0;
        final assetName = entry['asset'] as String? ?? '';
        if (relPath.isEmpty || expectedHash.isEmpty || assetName.isEmpty) {
          continue;
        }
        // Prevent path traversal outside app directory.
        if (relPath.startsWith('/') || relPath.contains('..')) {
          continue;
        }

        final localFile = File(
          '$appDir${Platform.pathSeparator}${relPath.replaceAll('/', Platform.pathSeparator)}',
        );

        bool needsDownload = !localFile.existsSync();
        if (!needsDownload) {
          final localHash = await _sha256File(localFile);
          needsDownload = localHash != expectedHash;
        }

        if (needsDownload) {
          deltaFiles.add(
            WindowsDeltaFile(
              relativePath: relPath,
              sha256: expectedHash,
              size: size,
              downloadUrl:
                  'https://github.com/$kVixoGithubRepo/releases/download/$tag/$assetName',
            ),
          );
          totalBytes += size;
        }
      }

      if (deltaFiles.isEmpty) {
        return VixoUpdateCheckResult(
          state: VixoUpdateState.upToDate,
          remoteVersion: remoteVersion,
        );
      }

      return VixoUpdateCheckResult(
        state: VixoUpdateState.windowsDeltaAvailable,
        remoteVersion: remoteVersion,
        deltaFiles: deltaFiles,
        totalDownloadBytes: totalBytes,
      );
    } catch (e) {
      debugPrint('[VixoUpdater] Windows delta check failed: $e');
      return VixoUpdateCheckResult(
        state: VixoUpdateState.error,
        errorMessage: e.toString(),
      );
    }
  }

  /// Downloads and installs the update.
  /// - On Android: downloads Shorebird patch; caller should prompt restart.
  /// - On Windows: downloads only changed files, launches detached updater
  ///   script, and exits the current process so files swap cleanly.
  Future<void> applyUpdate(
    VixoUpdateCheckResult result, {
    void Function(double progress)? onProgress,
  }) async {
    if (result.state == VixoUpdateState.patchAvailable) {
      onProgress?.call(0.2);
      await _shorebird.update(track: _androidTrack);
      onProgress?.call(1.0);
      return;
    }

    if (result.state == VixoUpdateState.windowsDeltaAvailable) {
      await _applyWindowsDelta(result, onProgress: onProgress);
    }
  }

  /// Closes the Android app cleanly so the downloaded Shorebird patch loads on
  /// next launch.
  void exitAppForRestart() {
    if (!kIsWeb && Platform.isAndroid) {
      SystemNavigator.pop();
    } else if (!kIsWeb && Platform.isWindows) {
      exit(0);
    }
  }

  Future<void> _applyWindowsDelta(
    VixoUpdateCheckResult result, {
    void Function(double progress)? onProgress,
  }) async {
    final stagingDir = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}vixo_update_${DateTime.now().millisecondsSinceEpoch}',
    );
    await stagingDir.create(recursive: true);

    final totalBytes = result.totalDownloadBytes > 0
        ? result.totalDownloadBytes
        : result.deltaFiles.length;
    int downloadedBytes = 0;

    final client = http.Client();
    try {
      for (final file in result.deltaFiles) {
        final targetFile = File(
          '${stagingDir.path}${Platform.pathSeparator}${file.relativePath.replaceAll('/', Platform.pathSeparator)}',
        );
        await targetFile.parent.create(recursive: true);

        final request = http.Request('GET', Uri.parse(file.downloadUrl))
          ..headers['User-Agent'] = 'Vixo-Updater/1.0';
        final response = await client
            .send(request)
            .timeout(const Duration(seconds: 60));

        if (response.statusCode != 200) {
          throw Exception(
            'Failed to download ${file.relativePath} (HTTP ${response.statusCode})',
          );
        }

        final sink = targetFile.openWrite();
        await for (final chunk in response.stream) {
          sink.add(chunk);
          if (result.totalDownloadBytes > 0) {
            downloadedBytes += chunk.length;
            onProgress?.call((downloadedBytes / totalBytes).clamp(0.0, 0.98));
          }
        }
        await sink.flush();
        await sink.close();

        // Verify SHA-256 integrity before swapping.
        final actualHash = await _sha256File(targetFile);
        if (actualHash != file.sha256) {
          throw Exception('Checksum mismatch for ${file.relativePath}');
        }

        if (result.totalDownloadBytes <= 0) {
          downloadedBytes += 1;
          onProgress?.call((downloadedBytes / totalBytes).clamp(0.0, 0.98));
        }
      }
    } finally {
      client.close();
    }

    onProgress?.call(1.0);

    final exePath = Platform.resolvedExecutable;
    final appDir = File(exePath).parent.path;
    final currentPid = pid;
    final scriptFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}vixo_apply_update.ps1',
    );

    String psEscape(String s) => s.replaceAll("'", "''");
    final scriptContent = '''
\$ErrorActionPreference = 'SilentlyContinue'
try {
  Wait-Process -Id $currentPid -Timeout 15
} catch {}
Start-Sleep -Milliseconds 400
\$src = '${psEscape(stagingDir.path)}'
\$dst = '${psEscape(appDir)}'
Copy-Item -Path "\$src\\*" -Destination \$dst -Recurse -Force
Remove-Item -Path \$src -Recurse -Force
Start-Process -FilePath '${psEscape(exePath)}'
Remove-Item -Path '${psEscape(scriptFile.path)}' -Force
''';

    await scriptFile.writeAsString(scriptContent, flush: true);

    await Process.start(
      'powershell.exe',
      [
        '-NoProfile',
        '-WindowStyle',
        'Hidden',
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        scriptFile.path,
      ],
      mode: ProcessStartMode.detached,
    );

    exit(0);
  }

  Future<String> _sha256File(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase();
  }

  /// Human-readable file size formatter (e.g. `4.2 MB`, `380 KB`).
  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
