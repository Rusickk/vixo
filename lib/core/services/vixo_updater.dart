import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import 'package:url_launcher/url_launcher.dart';

/// GitHub repository in `owner/repo` format.
const String kVixoGithubRepo = String.fromEnvironment(
  'VIXO_GITHUB_REPO',
  defaultValue: 'Rusickk/vixo',
);

enum VixoUpdateState {
  upToDate,
  patchAvailable,
  fullReleaseAvailable,
  restartRequired,
  notConfigured,
  error,
}

class VixoUpdateCheckResult {
  const VixoUpdateCheckResult({
    required this.state,
    this.remoteVersion,
    this.releaseDownloadUrl,
    this.totalDownloadBytes = 0,
    this.errorMessage,
  });

  final VixoUpdateState state;
  final String? remoteVersion;
  final String? releaseDownloadUrl;
  final int totalDownloadBytes;
  final String? errorMessage;

  bool get hasActionableUpdate =>
      state == VixoUpdateState.patchAvailable ||
      state == VixoUpdateState.fullReleaseAvailable ||
      state == VixoUpdateState.restartRequired;
}

/// Unified updater for Vixo (Android + Windows):
/// 1. **Full Releases (GitHub Releases):** detects newer `vX.YYY` releases
///    above the installed base binary:
///    - Android: opens direct APK download link (installs over existing app,
///      preserving all settings).
///    - Windows: downloads `Windows-x64.zip`, extracts and replaces files in
///      the app folder on exit (settings live in `%APPDATA%` and stay intact).
/// 2. **OTA Patches (Shorebird):** downloads lightweight Dart-only patches.
/// 3. **Manual restart only:** closes cleanly (`exit(0)`) so the user reopens
///    Vixo manually without fragile relaunch scripts.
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

  /// Parses `v0.004` -> `4`, `v1.000` -> `1000`. Returns `null` if invalid.
  static int? parseTagSequence(String tag) {
    final clean = tag.startsWith('v') ? tag.substring(1) : tag;
    final match = RegExp(r'^(\d+)\.(\d{3})$').firstMatch(clean);
    if (match == null) return null;
    final major = int.tryParse(match.group(1)!) ?? 0;
    final minor = int.tryParse(match.group(2)!) ?? 0;
    return major * 1000 + minor;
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

  /// Checks for:
  /// 1) A newer Full Release on GitHub Releases (`vX.YYY` > installed base),
  /// 2) An available Shorebird OTA patch on `stable`.
  Future<VixoUpdateCheckResult> checkForUpdate() async {
    if (kIsWeb) {
      return const VixoUpdateCheckResult(state: VixoUpdateState.notConfigured);
    }

    // 1. Check GitHub Releases for a newer Full Release (APK / Windows Zip)
    final fullRelease = await _checkFullRelease();
    if (fullRelease != null) {
      return fullRelease;
    }

    // 2. Check Shorebird OTA patch
    if (!_shorebird.isAvailable) {
      return const VixoUpdateCheckResult(state: VixoUpdateState.upToDate);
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
            state: VixoUpdateState.upToDate,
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

  Future<VixoUpdateCheckResult?> _checkFullRelease() async {
    if (kVixoGithubRepo.isEmpty) return null;
    try {
      final info = await PackageInfo.fromPlatform();
      final baseSeq = int.tryParse(info.buildNumber) ?? 1;

      final uri = Uri.parse(
        'https://api.github.com/repos/$kVixoGithubRepo/releases/latest',
      );
      final resp = await http
          .get(
            uri,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Vixo-Updater/1.0',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (resp.statusCode != 200) return null;

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final tagName = data['tag_name'] as String? ?? '';
      final remoteSeq = parseTagSequence(tagName);
      if (remoteSeq == null || remoteSeq <= baseSeq) {
        return null;
      }

      final assets = (data['assets'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>();

      String? downloadUrl;
      int downloadSize = 0;

      for (final asset in assets) {
        final name = (asset['name'] as String? ?? '').toLowerCase();
        final url = asset['browser_download_url'] as String?;
        final size = (asset['size'] as num?)?.toInt() ?? 0;
        if (url == null) continue;

        if (Platform.isAndroid && name.endsWith('.apk')) {
          downloadUrl = url;
          downloadSize = size;
          break;
        }
        if (Platform.isWindows && name.endsWith('.zip')) {
          downloadUrl = url;
          downloadSize = size;
          break;
        }
      }

      if (downloadUrl == null) return null;

      return VixoUpdateCheckResult(
        state: VixoUpdateState.fullReleaseAvailable,
        remoteVersion: tagName,
        releaseDownloadUrl: downloadUrl,
        totalDownloadBytes: downloadSize,
      );
    } catch (e) {
      debugPrint('[VixoUpdater] GitHub release check failed: $e');
      return null;
    }
  }

  /// Applies either a Shorebird OTA patch or a Full Release update.
  /// Returns `true` when the app should prompt the user to close & reopen.
  Future<bool> applyUpdate(
    VixoUpdateCheckResult result, {
    void Function(double progress, {bool extracting})? onProgress,
  }) async {
    if (result.state == VixoUpdateState.patchAvailable) {
      onProgress?.call(0.25);
      await _shorebird.update(track: _track);
      onProgress?.call(1.0);
      return true;
    }

    if (result.state == VixoUpdateState.fullReleaseAvailable) {
      final url = result.releaseDownloadUrl;
      if (url == null || url.isEmpty) return false;

      if (Platform.isAndroid) {
        final launched = await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
        if (!launched) {
          throw Exception('Could not open APK download URL');
        }
        return false;
      }

      if (Platform.isWindows) {
        await _applyWindowsFullRelease(
          url,
          totalBytes: result.totalDownloadBytes,
          onProgress: onProgress,
        );
        return false; // Process exits cleanly after staging copy script
      }
    }

    return false;
  }

  /// Downloads Windows portable zip, extracts into temp, schedules a silent
  /// PowerShell copy over the app directory on exit (preserving `%APPDATA%`
  /// settings), and exits so the user reopens Vixo manually.
  Future<void> _applyWindowsFullRelease(
    String downloadUrl, {
    required int totalBytes,
    void Function(double progress, {bool extracting})? onProgress,
  }) async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final tempPath = Directory.systemTemp.path;
    final zipFile = File('$tempPath${Platform.pathSeparator}vixo_rel_$ts.zip');
    final stagingDir = Directory(
      '$tempPath${Platform.pathSeparator}vixo_rel_$ts',
    );

    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse(downloadUrl))
        ..headers['User-Agent'] = 'Vixo-Updater/1.0';
      final resp = await client.send(req).timeout(const Duration(seconds: 120));
      if (resp.statusCode != 200) {
        throw Exception('HTTP ${resp.statusCode}');
      }

      final expected = totalBytes > 0 ? totalBytes : (resp.contentLength ?? 0);
      int received = 0;
      final sink = zipFile.openWrite();
      await for (final chunk in resp.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (expected > 0) {
          onProgress?.call((received / expected).clamp(0.0, 0.90));
        }
      }
      await sink.flush();
      await sink.close();
    } finally {
      client.close();
    }

    onProgress?.call(0.95, extracting: true);

    String psEscape(String s) => s.replaceAll("'", "''");
    final extractResult = await Process.run(
      'powershell.exe',
      [
        '-NoProfile',
        '-Command',
        "Expand-Archive -LiteralPath '${psEscape(zipFile.path)}' -DestinationPath '${psEscape(stagingDir.path)}' -Force",
      ],
    );

    if (extractResult.exitCode != 0) {
      throw Exception('Extract failed: ${extractResult.stderr}');
    }

    final exePath = Platform.resolvedExecutable;
    final appDir = File(exePath).parent.path;
    final scriptFile = File(
      '$tempPath${Platform.pathSeparator}vixo_apply_rel_$ts.ps1',
    );

    // Copies new files over appDir once vixo.exe exits, cleans temp, and stops
    // without auto-relaunching so the user reopens Vixo cleanly themselves.
    // User settings live in %APPDATA%\app.vixo\vixo and are never touched.
    final scriptContent = '''
\$ErrorActionPreference = 'SilentlyContinue'
try { Wait-Process -Id $pid -Timeout 15 } catch {}
Start-Sleep -Milliseconds 500
\$src = '${psEscape(stagingDir.path)}'
\$dst = '${psEscape(appDir)}'
Copy-Item -Path "\$src\\*" -Destination \$dst -Recurse -Force
Remove-Item -Path \$src -Recurse -Force
Remove-Item -Path '${psEscape(zipFile.path)}' -Force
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

  /// Cleanly closes the app so the user can reopen it manually to apply the
  /// downloaded OTA patch.
  void closeAppForManualRestart() {
    if (kIsWeb) return;
    exit(0);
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
