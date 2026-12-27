import 'package:flutter/material.dart';

import '../icons/vixo_icons.dart';
import '../l10n/app_strings.dart';
import '../services/vixo_updater.dart';
import '../theme/vixo_colors.dart';
import '../theme/vixo_spacing.dart';
import '../theme/vixo_typography.dart';
import 'vixo_bottom_sheet.dart';
import 'vixo_buttons.dart';

/// Opens the Vixo OTA / Delta Update bottom sheet.
/// If [initialResult] is provided, renders it immediately; otherwise checks for
/// updates upon opening.
Future<void> showVixoUpdateSheet(
  BuildContext context, {
  VixoUpdateCheckResult? initialResult,
}) {
  final strings = AppStrings.of(context);
  return showVixoBottomSheet<void>(
    context: context,
    title: strings.checkForUpdates,
    builder: (context, _) => _UpdateSheetBody(initialResult: initialResult),
  );
}

class _UpdateSheetBody extends StatefulWidget {
  const _UpdateSheetBody({this.initialResult});

  final VixoUpdateCheckResult? initialResult;

  @override
  State<_UpdateSheetBody> createState() => _UpdateSheetBodyState();
}

class _UpdateSheetBodyState extends State<_UpdateSheetBody> {
  VixoUpdateCheckResult? _result;
  bool _checking = false;
  bool _downloading = false;
  double _progress = 0;
  String? _downloadError;

  @override
  void initState() {
    super.initState();
    _result = widget.initialResult;
    if (_result == null) {
      _runCheck();
    }
  }

  Future<void> _runCheck() async {
    setState(() {
      _checking = true;
      _downloadError = null;
    });
    final res = await VixoUpdater.instance.checkForUpdate();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _result = res;
    });
  }

  Future<void> _startUpdate() async {
    final res = _result;
    if (res == null || _downloading) return;

    setState(() {
      _downloading = true;
      _progress = 0;
      _downloadError = null;
    });

    try {
      await VixoUpdater.instance.applyUpdate(
        res,
        onProgress: (p) {
          if (!mounted) return;
          setState(() => _progress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _result = const VixoUpdateCheckResult(
          state: VixoUpdateState.restartRequired,
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_checking) ...[
            const SizedBox(height: 12),
            const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: VixoColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              strings.checkingUpdates,
              textAlign: TextAlign.center,
              style: VixoTypography.bodySmall,
            ),
            const SizedBox(height: 12),
          ] else if (_downloading) ...[
            const SizedBox(height: 8),
            Text(
              strings.updateDownloading,
              textAlign: TextAlign.center,
              style: VixoTypography.cardTitle,
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(VixoSpacing.radiusPill),
              child: LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                minHeight: 6,
                backgroundColor: VixoColors.surfaceElevated,
                color: VixoColors.accent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(_progress * 100).round()}%',
              textAlign: TextAlign.center,
              style: VixoTypography.caption,
            ),
            const SizedBox(height: 8),
          ] else if (_downloadError != null) ...[
            Text(
              strings.updateError,
              textAlign: TextAlign.center,
              style: VixoTypography.cardTitle,
            ),
            const SizedBox(height: 6),
            Text(
              _downloadError!,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: VixoTypography.bodySmall,
            ),
            const SizedBox(height: 18),
            VixoPrimaryButton(
              label: strings.retry,
              onTap: _startUpdate,
            ),
          ] else if (_result != null) ...[
            _buildResultContent(strings, _result!),
          ],
        ],
      ),
    );
  }

  Widget _buildResultContent(
    AppStrings strings,
    VixoUpdateCheckResult res,
  ) {
    switch (res.state) {
      case VixoUpdateState.patchAvailable:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.updateAvailable,
              textAlign: TextAlign.center,
              style: VixoTypography.cardTitle,
            ),
            const SizedBox(height: 6),
            Text(
              strings.updatePatchDesc,
              textAlign: TextAlign.center,
              style: VixoTypography.bodySmall,
            ),
            const SizedBox(height: 20),
            VixoPrimaryButton(
              label: strings.updateNow,
              iconAsset: VixoIcons.download,
              onTap: _startUpdate,
            ),
          ],
        );

      case VixoUpdateState.windowsDeltaAvailable:
        final sizeStr = VixoUpdater.formatBytes(res.totalDownloadBytes);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              res.remoteVersion != null
                  ? '${strings.updateAvailable} · v${res.remoteVersion}'
                  : strings.updateAvailable,
              textAlign: TextAlign.center,
              style: VixoTypography.cardTitle,
            ),
            const SizedBox(height: 6),
            Text(
              strings.updateDeltaDesc(res.deltaFiles.length, sizeStr),
              textAlign: TextAlign.center,
              style: VixoTypography.bodySmall,
            ),
            const SizedBox(height: 20),
            VixoPrimaryButton(
              label: strings.updateNow,
              iconAsset: VixoIcons.download,
              onTap: _startUpdate,
            ),
          ],
        );

      case VixoUpdateState.restartRequired:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.updateReadyRestart,
              textAlign: TextAlign.center,
              style: VixoTypography.cardTitle,
            ),
            const SizedBox(height: 6),
            Text(
              strings.updateReadyRestartDesc,
              textAlign: TextAlign.center,
              style: VixoTypography.bodySmall,
            ),
            const SizedBox(height: 20),
            VixoPrimaryButton(
              label: strings.restartNow,
              iconAsset: VixoIcons.forward,
              onTap: VixoUpdater.instance.exitAppForRestart,
            ),
          ],
        );

      case VixoUpdateState.upToDate:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const VixoIcon(
                VixoIcons.check,
                size: 28,
                color: VixoColors.textPrimary,
              ),
              const SizedBox(height: 10),
              Text(
                strings.updateUpToDate,
                textAlign: TextAlign.center,
                style: VixoTypography.cardTitle,
              ),
            ],
          ),
        );

      case VixoUpdateState.notConfigured:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            strings.updateNotConfigured,
            textAlign: TextAlign.center,
            style: VixoTypography.bodySmall,
          ),
        );

      case VixoUpdateState.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.updateError,
              textAlign: TextAlign.center,
              style: VixoTypography.cardTitle,
            ),
            if (res.errorMessage != null) ...[
              const SizedBox(height: 6),
              Text(
                res.errorMessage!,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: VixoTypography.bodySmall,
              ),
            ],
            const SizedBox(height: 18),
            VixoPrimaryButton(
              label: strings.retry,
              onTap: _runCheck,
            ),
          ],
        );
    }
  }
}
