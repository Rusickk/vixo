import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/platform/window_config.dart';
import '../../../core/theme/vixo_spacing.dart';
import '../../../core/theme/vixo_typography.dart';
import '../../../core/widgets/vixo_back_button.dart';

/// Downloads page (currently empty placeholder).
class DownloadsPage extends StatelessWidget {
  const DownloadsPage({super.key});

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
                Text(strings.navDownloads, style: VixoTypography.heading),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
