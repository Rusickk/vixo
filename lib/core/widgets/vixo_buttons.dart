import 'package:flutter/material.dart';

import '../icons/vixo_icons.dart';
import '../theme/vixo_colors.dart';
import '../theme/vixo_spacing.dart';
import '../theme/vixo_typography.dart';

/// Primary flat white pill CTA button (e.g. "Смотреть") with optional Solar icon.
/// Zero shadows, crisp hover and pressed states.
class VixoPrimaryButton extends StatefulWidget {
  const VixoPrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.iconAsset,
    this.height = 46,
    this.horizontalPadding = 24,
  });

  final String label;
  final VoidCallback? onTap;
  final String? iconAsset;
  final double height;
  final double horizontalPadding;

  @override
  State<VixoPrimaryButton> createState() => _VixoPrimaryButtonState();
}

class _VixoPrimaryButtonState extends State<VixoPrimaryButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color background;
    if (_pressed) {
      background = const Color(0xFFD1D1D6);
    } else if (_hovered) {
      background = VixoColors.accentHover;
    } else {
      background = VixoColors.accent;
    }

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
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
          height: widget.height,
          padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(VixoSpacing.radiusPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.iconAsset != null) ...[
                VixoIcon(
                  widget.iconAsset!,
                  size: 18,
                  color: VixoColors.background,
                ),
                const SizedBox(width: VixoSpacing.xs),
              ],
              Text(
                widget.label,
                style: VixoTypography.button.copyWith(
                  color: VixoColors.background,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gray circular icon button for secondary actions ("Добавить", "Трейлер", "Скачать").
/// Flat surface with subtle 1px translucent border, zero shadows.
class VixoCircleIconButton extends StatefulWidget {
  const VixoCircleIconButton({
    super.key,
    required this.iconAsset,
    required this.onTap,
    this.label,
    this.tooltip,
    this.active = false,
    this.size = 46,
    this.iconSize = 20,
  });

  final String iconAsset;
  final VoidCallback? onTap;
  final String? label;
  final String? tooltip;
  final bool active;
  final double size;
  final double iconSize;

  @override
  State<VixoCircleIconButton> createState() => _VixoCircleIconButtonState();
}

class _VixoCircleIconButtonState extends State<VixoCircleIconButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color background;
    if (_pressed) {
      background = const Color(0xFF303036).withValues(alpha: 0.94);
    } else if (_hovered) {
      background = const Color(0xFF26262B).withValues(alpha: 0.86);
    } else if (widget.active) {
      background = const Color(0xFF242429).withValues(alpha: 0.84);
    } else {
      background = VixoColors.surfaceElevated.withValues(alpha: 0.72);
    }

    Widget circle = MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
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
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: VixoIcon(
              widget.iconAsset,
              size: widget.iconSize,
              color: VixoColors.textPrimary,
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null && widget.label == null) {
      circle = Tooltip(message: widget.tooltip!, child: circle);
    }

    if (widget.label == null) {
      return circle;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        circle,
        const SizedBox(height: 6),
        Text(
          widget.label!,
          style: VixoTypography.caption.copyWith(
            color: _hovered
                ? VixoColors.textPrimary
                : VixoColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
