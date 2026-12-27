import 'package:flutter/widgets.dart';

import '../../../../core/icons/vixo_icons.dart';
import '../../../../core/settings/vixo_settings.dart';
import '../../../../core/theme/vixo_colors.dart';
import '../../../../core/theme/vixo_spacing.dart';
import 'nav_destination.dart';

/// Flat AMOLED bottom navigation bar for mobile screens (zero shadows).
class MobileBottomBar extends StatelessWidget {
  const MobileBottomBar({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<NavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VixoSettings.instance.canvasColor,
        border: const Border(
          top: BorderSide(color: VixoColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: VixoSpacing.mobileBottomBarHeight,
          child: Row(
            children: [
              for (final item in destinations)
                Expanded(
                  child: _MobileBarItem(
                    destination: item,
                    active: item.index == currentIndex,
                    onTap: () => onSelect(item.index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileBarItem extends StatelessWidget {
  const _MobileBarItem({
    required this.destination,
    required this.active,
    required this.onTap,
  });

  final NavDestination destination;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: destination.label,
      selected: active,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: VixoIcon(
            destination.icon.resolve(active: active),
            size: 24,
            color: active ? VixoColors.iconActive : VixoColors.iconInactive,
          ),
        ),
      ),
    );
  }
}
