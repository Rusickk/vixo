import 'package:flutter/material.dart';

import '../theme/vixo_colors.dart';
import '../theme/vixo_spacing.dart';
import '../theme/vixo_typography.dart';

/// Flat monochrome AMOLED segmented tab switcher (zero shadows).
class VixoSegmentedTabs extends StatelessWidget {
  const VixoSegmentedTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: VixoColors.surfaceElevated.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(VixoSpacing.radiusMedia),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: _TabPill(
                label: tabs[i],
                selected: i == selectedIndex,
                onTap: () => onChanged(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabPill extends StatefulWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_TabPill> createState() => _TabPillState();
}

class _TabPillState extends State<_TabPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: widget.selected
                ? const Color(0xFF303036).withValues(alpha: 0.94)
                : _hovered
                    ? const Color(0xFF26262B).withValues(alpha: 0.86)
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(VixoSpacing.radiusSm + 1),
          ),
          child: Center(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: widget.selected
                  ? VixoTypography.button
                  : VixoTypography.navLabel.copyWith(
                      color: _hovered
                          ? VixoColors.textPrimary
                          : VixoColors.textSecondary,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
