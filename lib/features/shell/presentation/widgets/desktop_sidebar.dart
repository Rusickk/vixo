import 'package:flutter/material.dart';

import '../../../../core/icons/vixo_icons.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/settings/vixo_settings.dart';
import '../../../../core/theme/vixo_colors.dart';
import '../../../../core/theme/vixo_spacing.dart';
import '../../../../core/theme/vixo_typography.dart';
import 'nav_destination.dart';

/// Flat AMOLED desktop sidebar — pure monochrome, pill-rounded active items, zero shadows.
class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.collapsed,
    required this.onSelect,
    required this.onToggleCollapse,
  });

  final List<NavDestination> destinations;
  final int currentIndex;
  final bool collapsed;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggleCollapse;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final width = collapsed
        ? VixoSpacing.sidebarCollapsedWidth
        : VixoSpacing.sidebarExpandedWidth;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: width,
      decoration: BoxDecoration(
        color: VixoSettings.instance.isMicaActive
            ? Colors.black.withValues(alpha: 0.28)
            : VixoColors.sidebarBackground,
        border: Border(
          right: BorderSide(
            color: Colors.white.withValues(alpha: 0.10),
            width: 1,
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Switch layout based on live animated width to prevent RenderFlex overflow.
          final isCompact = constraints.maxWidth < 150;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SidebarHeader(
                toggleTooltip: collapsed
                    ? strings.expandSidebar
                    : strings.collapseSidebar,
                onToggleCollapse: onToggleCollapse,
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: VixoSpacing.sm,
                    vertical: VixoSpacing.xs,
                  ),
                  itemCount: destinations.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: VixoSpacing.xxs),
                  itemBuilder: (context, index) {
                    final item = destinations[index];
                    return _SidebarItem(
                      destination: item,
                      active: item.index == currentIndex,
                      compact: isCompact,
                      onTap: () => onSelect(item.index),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SidebarHeader extends StatefulWidget {
  const _SidebarHeader({
    required this.toggleTooltip,
    required this.onToggleCollapse,
  });

  final String toggleTooltip;
  final VoidCallback onToggleCollapse;

  @override
  State<_SidebarHeader> createState() => _SidebarHeaderState();
}

class _SidebarHeaderState extends State<_SidebarHeader> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          VixoSpacing.sm,
          VixoSpacing.xs,
          VixoSpacing.sm,
          0,
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Tooltip(
            message: widget.toggleTooltip,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onToggleCollapse,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 47,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _hovered
                        ? const Color(0xFF26262B).withValues(alpha: 0.86)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(
                      VixoSpacing.radiusPill,
                    ),
                  ),
                  child: Center(
                    child: VixoIcon(
                      VixoIcons.sidebar.linear,
                      size: 20,
                      color: _hovered
                          ? VixoColors.textPrimary
                          : VixoColors.iconInactive,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  const _SidebarItem({
    required this.destination,
    required this.active,
    required this.compact,
    required this.onTap,
  });

  final NavDestination destination;
  final bool active;
  final bool compact;
  final VoidCallback onTap;

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor;
    if (_pressed) {
      backgroundColor = const Color(0xFF303036).withValues(alpha: 0.94);
    } else if (widget.active) {
      backgroundColor = VixoColors.surfaceElevated.withValues(alpha: 0.72);
    } else if (_hovered) {
      backgroundColor = VixoColors.surface.withValues(alpha: 0.68);
    } else {
      backgroundColor = Colors.transparent;
    }

    final iconColor = widget.active || _hovered
        ? VixoColors.iconActive
        : VixoColors.iconInactive;

    final content = MouseRegion(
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
          duration: const Duration(milliseconds: 120),
          height: 44,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 0 : VixoSpacing.md,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(VixoSpacing.radiusPill),
          ),
          child: widget.compact
              ? Center(
                  child: VixoIcon(
                    widget.destination.icon.resolve(active: widget.active),
                    size: 21,
                    color: iconColor,
                  ),
                )
              : Row(
                  children: [
                    VixoIcon(
                      widget.destination.icon.resolve(active: widget.active),
                      size: 21,
                      color: iconColor,
                    ),
                    const SizedBox(width: VixoSpacing.sm),
                    Expanded(
                      child: Text(
                        widget.destination.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: widget.active
                            ? VixoTypography.navLabelActive
                            : VixoTypography.navLabel.copyWith(
                                color: _hovered
                                    ? VixoColors.textPrimary
                                    : VixoColors.textSecondary,
                              ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );

    if (widget.compact) {
      return Tooltip(
        message: widget.destination.label,
        child: content,
      );
    }

    return content;
  }
}
