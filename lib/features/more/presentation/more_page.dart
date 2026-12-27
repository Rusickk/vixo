import 'package:flutter/material.dart';

import '../../../core/icons/vixo_icons.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/settings/vixo_settings.dart';
import '../../../core/theme/vixo_colors.dart';
import '../../../core/theme/vixo_spacing.dart';
import '../../../core/theme/vixo_typography.dart';
import '../../../core/widgets/vixo_buttons.dart';

/// Temporary UI sandbox & quick settings in "Ещё" (buttons + image proxy toggle).
class MorePage extends StatefulWidget {
  const MorePage({super.key});

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  bool _inLibrary = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;
    final horizontalPad = isDesktop ? 20.0 : 16.0;

    return ColoredBox(
      color: VixoColors.background,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            isDesktop ? 14 : VixoSpacing.md,
            horizontalPad,
            VixoSpacing.xxl,
          ),
          children: [
            Align(
              alignment: isDesktop ? Alignment.centerLeft : Alignment.center,
              child: Text(
                strings.navMore,
                style: VixoTypography.heading,
              ),
            ),
            const SizedBox(height: VixoSpacing.lg),

            // Quick image proxy toggle (wsrv.nl vs direct TMDB)
            ListenableBuilder(
              listenable: VixoSettings.instance,
              builder: (context, _) {
                final useProxy = VixoSettings.instance.useImageProxy;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: VixoSpacing.md,
                    vertical: VixoSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: VixoColors.surface,
                    borderRadius: BorderRadius.circular(VixoSpacing.radiusMedia),
                    border: Border.all(color: VixoColors.border, width: 1),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Прокси картинок',
                              style: VixoTypography.cardTitle,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Загрузка постеров через wsrv.nl (для обхода блокировок TMDB)',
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
                        inactiveTrackColor: VixoColors.surfaceElevated,
                        onChanged: VixoSettings.instance.setUseImageProxy,
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: VixoSpacing.xl),

            // Action buttons
            Wrap(
              spacing: VixoSpacing.sm,
              runSpacing: VixoSpacing.md,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                VixoPrimaryButton(
                  label: 'Смотреть',
                  iconAsset: VixoIcons.play,
                  onTap: () {},
                ),
                const SizedBox(width: VixoSpacing.xs),
                VixoCircleIconButton(
                  iconAsset: _inLibrary ? VixoIcons.check : VixoIcons.add,
                  tooltip: _inLibrary ? 'В списке' : 'Добавить',
                  active: _inLibrary,
                  onTap: () => setState(() => _inLibrary = !_inLibrary),
                ),
                VixoCircleIconButton(
                  iconAsset: VixoIcons.trailer,
                  tooltip: 'Трейлер',
                  onTap: () {},
                ),
                VixoCircleIconButton(
                  iconAsset: VixoIcons.download,
                  tooltip: 'Скачать',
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
                  label: _inLibrary ? 'В списке' : 'Добавить',
                  active: _inLibrary,
                  onTap: () => setState(() => _inLibrary = !_inLibrary),
                ),
                VixoCircleIconButton(
                  iconAsset: VixoIcons.trailer,
                  label: 'Трейлер',
                  onTap: () {},
                ),
                VixoCircleIconButton(
                  iconAsset: VixoIcons.download,
                  label: 'Скачать',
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
