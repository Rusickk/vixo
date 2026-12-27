import 'package:flutter/material.dart';

import '../../../core/icons/vixo_icons.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/platform/window_config.dart';
import '../../../core/services/vixo_updater.dart';
import '../../../core/settings/vixo_settings.dart';
import '../../../core/theme/vixo_colors.dart';
import '../../../core/theme/vixo_spacing.dart';
import '../../../core/theme/vixo_typography.dart';
import '../../../core/widgets/update_sheet.dart';
import '../../../core/widgets/vixo_back_button.dart';
import '../../../core/widgets/vixo_segmented_tabs.dart';

/// Minimalist AMOLED Settings page (language, proxy, layout, Mica, updates).
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _versionLabel = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final isRu = VixoSettings.instance.lang != 'en';
    final label = await VixoUpdater.instance.getVersionLabel(
      patchWord: isRu ? 'патч' : 'patch',
    );
    if (!mounted) return;
    setState(() => _versionLabel = label);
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
            Row(
              children: [
                const VixoBackButton(),
                const SizedBox(width: VixoSpacing.sm),
                Text(strings.navSettings, style: VixoTypography.heading),
              ],
            ),
            const SizedBox(height: VixoSpacing.xl),

            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListenableBuilder(
                listenable: VixoSettings.instance,
                builder: (context, _) {
                  final lang = VixoSettings.instance.lang;
                  final useProxy = VixoSettings.instance.useImageProxy;
                  final useMica = VixoSettings.instance.useWindowsMica;
                  final largeBackdrop =
                      VixoSettings.instance.largeMobileBackdrop;
                  final isBeta = VixoSettings.instance.isBetaChannel;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Language setting
                      Text(
                        strings.settingsLanguage,
                        style: VixoTypography.cardTitle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        strings.settingsLanguageDesc,
                        style: VixoTypography.bodySmall,
                      ),
                      const SizedBox(height: VixoSpacing.sm),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: VixoSegmentedTabs(
                          tabs: const ['Русский', 'English'],
                          selectedIndex: lang == 'en' ? 1 : 0,
                          onChanged: (i) =>
                              VixoSettings.instance.setLang(i == 1 ? 'en' : 'ru'),
                        ),
                      ),

                      const SizedBox(height: VixoSpacing.lg),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                      const SizedBox(height: VixoSpacing.lg),

                      // Image proxy toggle
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.settingsImageProxy,
                                  style: VixoTypography.cardTitle,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  strings.settingsImageProxyDesc,
                                  style: VixoTypography.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: VixoSpacing.md),
                          Switch(
                            value: useProxy,
                            activeThumbColor: VixoColors.background,
                            activeTrackColor: VixoColors.textPrimary,
                            inactiveThumbColor: VixoColors.textSecondary,
                            inactiveTrackColor:
                                VixoColors.surfaceElevated
                                    .withValues(alpha: 0.72),
                            trackOutlineColor:
                                const WidgetStatePropertyAll(Colors.transparent),
                            onChanged: VixoSettings.instance.setUseImageProxy,
                          ),
                        ],
                      ),

                      if (!isDesktop) ...[
                        const SizedBox(height: VixoSpacing.lg),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                        const SizedBox(height: VixoSpacing.lg),

                        // Large mobile backdrop toggle (mobile layout only)
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    strings.settingsLargeBackdrop,
                                    style: VixoTypography.cardTitle,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    strings.settingsLargeBackdropDesc,
                                    style: VixoTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: VixoSpacing.md),
                            Switch(
                              value: largeBackdrop,
                              activeThumbColor: VixoColors.background,
                              activeTrackColor: VixoColors.textPrimary,
                              inactiveThumbColor: VixoColors.textSecondary,
                              inactiveTrackColor: VixoColors.surfaceElevated
                                  .withValues(alpha: 0.72),
                              trackOutlineColor: const WidgetStatePropertyAll(
                                Colors.transparent,
                              ),
                              onChanged:
                                  VixoSettings.instance.setLargeMobileBackdrop,
                            ),
                          ],
                        ),
                      ],

                      if (WindowConfig.isWindowsDesktop) ...[
                        const SizedBox(height: VixoSpacing.lg),
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                        const SizedBox(height: VixoSpacing.lg),

                        // Windows 11 Mica backdrop toggle (desktop Windows only)
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    strings.settingsMica,
                                    style: VixoTypography.cardTitle,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    strings.settingsMicaDesc,
                                    style: VixoTypography.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: VixoSpacing.md),
                            Switch(
                              value: useMica,
                              activeThumbColor: VixoColors.background,
                              activeTrackColor: VixoColors.textPrimary,
                              inactiveThumbColor: VixoColors.textSecondary,
                              inactiveTrackColor:
                                  VixoColors.surfaceElevated
                                      .withValues(alpha: 0.72),
                              trackOutlineColor: const WidgetStatePropertyAll(
                                Colors.transparent,
                              ),
                              onChanged:
                                  VixoSettings.instance.setUseWindowsMica,
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: VixoSpacing.lg),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                      const SizedBox(height: VixoSpacing.lg),

                      // Update channel (Release / Beta)
                      Text(
                        strings.settingsUpdateChannel,
                        style: VixoTypography.cardTitle,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        strings.settingsUpdateChannelDesc,
                        style: VixoTypography.bodySmall,
                      ),
                      const SizedBox(height: VixoSpacing.sm),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: VixoSegmentedTabs(
                          tabs: [strings.channelRelease, strings.channelBeta],
                          selectedIndex: isBeta ? 1 : 0,
                          onChanged: (i) => VixoSettings.instance
                              .setUpdateChannel(i == 1 ? 'beta' : 'release'),
                        ),
                      ),
                      const SizedBox(height: VixoSpacing.md),

                      // Check for updates button + version caption
                      Row(
                        children: [
                          _CheckUpdateButton(
                            label: strings.checkForUpdates,
                            onTap: () => showVixoUpdateSheet(context),
                          ),
                          if (_versionLabel.isNotEmpty) ...[
                            const SizedBox(width: VixoSpacing.md),
                            Text(
                              '${strings.appVersion} $_versionLabel',
                              style: VixoTypography.caption,
                            ),
                          ],
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckUpdateButton extends StatefulWidget {
  const _CheckUpdateButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_CheckUpdateButton> createState() => _CheckUpdateButtonState();
}

class _CheckUpdateButtonState extends State<_CheckUpdateButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = _pressed
        ? const Color(0xFF303036).withValues(alpha: 0.94)
        : (_hovered
            ? const Color(0xFF26262B).withValues(alpha: 0.86)
            : VixoColors.surfaceElevated.withValues(alpha: 0.72));

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(VixoSpacing.radiusPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const VixoIcon(
                VixoIcons.forward,
                size: 16,
                color: VixoColors.textPrimary,
              ),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: VixoTypography.button.copyWith(
                  color: VixoColors.textPrimary,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
