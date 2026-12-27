import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/icons/vixo_icons.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/vixo_colors.dart';
import '../../../../core/theme/vixo_spacing.dart';
import '../../../../core/theme/vixo_typography.dart';
import '../../../../core/widgets/vixo_bottom_sheet.dart';

/// Shows the Android Material 3 style "Ещё" bottom sheet with 2 borderless tiles
/// ("Настройки" and "Dev") and subtle press scale animation.
Future<void> showMoreMenuSheet(
  BuildContext context, {
  required String currentLocation,
}) {
  final strings = AppStrings.of(context);

  return showVixoBottomSheet<void>(
    context: context,
    title: strings.navMore,
    builder: (sheetContext, _) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          VixoSpacing.md,
          4,
          VixoSpacing.md,
          VixoSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _MenuTile(
                    iconAsset: VixoIcons.settings.linear,
                    label: strings.navSettings,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      if (currentLocation != AppRoutes.settings) {
                        context.push(AppRoutes.settings);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MenuTile(
                    iconAsset: VixoIcons.download,
                    label: strings.navDownloads,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      if (currentLocation != AppRoutes.downloads) {
                        context.push(AppRoutes.downloads);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _MenuTile(
              iconAsset: VixoIcons.sidebar.linear,
              label: 'Dev',
              height: 68,
              horizontal: true,
              onTap: () {
                Navigator.of(sheetContext).pop();
                if (currentLocation != AppRoutes.dev) {
                  context.push(AppRoutes.dev);
                }
              },
            ),
          ],
        ),
      );
    },
  );
}

class _MenuTile extends StatefulWidget {
  const _MenuTile({
    required this.iconAsset,
    required this.label,
    required this.onTap,
    this.height = 108,
    this.horizontal = false,
  });

  final String iconAsset;
  final String label;
  final VoidCallback onTap;
  final double height;
  final bool horizontal;

  @override
  State<_MenuTile> createState() => _MenuTileState();
}

class _MenuTileState extends State<_MenuTile> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color background;
    if (_pressed) {
      background = const Color(0xFF303036).withValues(alpha: 0.94);
    } else if (_hovered) {
      background = const Color(0xFF26262B).withValues(alpha: 0.86);
    } else {
      background = VixoColors.surfaceElevated.withValues(alpha: 0.72);
    }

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
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            height: widget.height,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(18),
            ),
            child: widget.horizontal
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      VixoIcon(
                        widget.iconAsset,
                        size: 22,
                        color: VixoColors.textPrimary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        widget.label,
                        style: VixoTypography.cardTitle.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      VixoIcon(
                        widget.iconAsset,
                        size: 24,
                        color: VixoColors.textPrimary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.label,
                        style: VixoTypography.cardTitle.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
