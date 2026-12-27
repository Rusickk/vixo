import 'package:flutter/widgets.dart';

import '../theme/vixo_spacing.dart';
import '../theme/vixo_typography.dart';

/// Clean, empty AMOLED page canvas for initial skeleton sections.
/// Shows only the minimal section header with zero clutter or shadows.
class EmptySectionView extends StatelessWidget {
  const EmptySectionView({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;

    return ColoredBox(
      color: const Color(0x00000000),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                isDesktop ? VixoSpacing.lg : VixoSpacing.md,
                isDesktop ? 14 : VixoSpacing.md,
                isDesktop ? VixoSpacing.lg : VixoSpacing.md,
                VixoSpacing.md,
              ),
              child: Align(
                alignment:
                    isDesktop ? Alignment.centerLeft : Alignment.center,
                child: Text(
                  title,
                  style: VixoTypography.heading,
                ),
              ),
            ),
            const Expanded(
              child: SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
