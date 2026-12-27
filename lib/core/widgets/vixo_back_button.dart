import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../icons/vixo_icons.dart';
import '../theme/vixo_colors.dart';

/// Global unified Back button used across ALL Vixo screens:
/// - Single consistent style everywhere (no per-screen overrides needed).
/// - No border, translucent gray circle matching secondary action buttons
///   ("Скачать", "Трейлер", "Добавить"), crisp Mage chevron-left icon.
/// - Non-fixed by design: place inside scrollable page content.
class VixoBackButton extends StatefulWidget {
  const VixoBackButton({
    super.key,
    this.onTap,
    this.size = 38,
  });

  final VoidCallback? onTap;
  final double size;

  @override
  State<VixoBackButton> createState() => _VixoBackButtonState();
}

class _VixoBackButtonState extends State<VixoBackButton> {
  bool _hovered = false;
  bool _pressed = false;

  void _handleTap() {
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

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
        onTap: _handleTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Padding(
              padding: EdgeInsets.only(right: 1.5),
              child: VixoIcon(
                VixoIcons.chevronLeft,
                size: 19,
                color: VixoColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
