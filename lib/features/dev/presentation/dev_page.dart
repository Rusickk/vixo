import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/icons/vixo_icons.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/platform/window_config.dart';
import '../../../core/theme/vixo_colors.dart';
import '../../../core/theme/vixo_spacing.dart';
import '../../../core/theme/vixo_typography.dart';
import '../../../core/widgets/vixo_back_button.dart';
import '../../../core/widgets/vixo_buttons.dart';

/// Developer sandbox ("Dev" inside "Ещё" menu):
/// - Direct video URL test launcher (MKV, MP4, M3U8, etc.)
/// - UI button templates
class DevPage extends StatefulWidget {
  const DevPage({super.key});

  @override
  State<DevPage> createState() => _DevPageState();
}

class _DevPageState extends State<DevPage> {
  final TextEditingController _urlController = TextEditingController();
  bool _inLibrary = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _openPlayer() {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;
    context.push(AppRoutes.playerPath(url));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;
    final horizontalPad = isDesktop ? 36.0 : 16.0;

    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            (isDesktop ? 14 : VixoSpacing.md) + WindowConfig.topInset,
            horizontalPad,
            VixoSpacing.xxl,
          ),
          children: [
            const Row(
              children: [
                VixoBackButton(),
                SizedBox(width: VixoSpacing.sm),
                Text('Dev', style: VixoTypography.heading),
              ],
            ),
            const SizedBox(height: VixoSpacing.xl),

            // Direct video URL player test block
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: VixoColors.surfaceElevated.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.centerLeft,
                    child: TextField(
                      controller: _urlController,
                      style: VixoTypography.body.copyWith(
                        color: VixoColors.textPrimary,
                      ),
                      cursorColor: VixoColors.accent,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.go,
                      onSubmitted: (_) => _openPlayer(),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: strings.videoUrlHint,
                        hintStyle: VixoTypography.body.copyWith(
                          color: VixoColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: VixoSpacing.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: VixoPrimaryButton(
                      label: strings.watch,
                      iconAsset: VixoIcons.play,
                      onTap: _openPlayer,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: VixoSpacing.xxl),

            // Button templates
            Wrap(
              spacing: VixoSpacing.sm,
              runSpacing: VixoSpacing.md,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                VixoPrimaryButton(
                  label: strings.watch,
                  iconAsset: VixoIcons.play,
                  onTap: () {},
                ),
                const SizedBox(width: VixoSpacing.xs),
                VixoCircleIconButton(
                  iconAsset: _inLibrary ? VixoIcons.check : VixoIcons.add,
                  tooltip: _inLibrary ? strings.inList : strings.add,
                  active: _inLibrary,
                  onTap: () => setState(() => _inLibrary = !_inLibrary),
                ),
                VixoCircleIconButton(
                  iconAsset: VixoIcons.trailer,
                  tooltip: strings.trailer,
                  onTap: () {},
                ),
                VixoCircleIconButton(
                  iconAsset: VixoIcons.download,
                  tooltip: strings.download,
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: VixoSpacing.lg),

            Wrap(
              spacing: VixoSpacing.lg,
              runSpacing: VixoSpacing.md,
              children: [
                VixoCircleIconButton(
                  iconAsset: _inLibrary ? VixoIcons.check : VixoIcons.add,
                  label: _inLibrary ? strings.inList : strings.add,
                  active: _inLibrary,
                  onTap: () => setState(() => _inLibrary = !_inLibrary),
                ),
                VixoCircleIconButton(
                  iconAsset: VixoIcons.trailer,
                  label: strings.trailer,
                  onTap: () {},
                ),
                VixoCircleIconButton(
                  iconAsset: VixoIcons.download,
                  label: strings.download,
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
