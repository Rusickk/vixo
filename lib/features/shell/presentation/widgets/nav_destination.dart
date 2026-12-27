import '../../../../core/icons/vixo_icons.dart';
import '../../../../core/l10n/app_strings.dart';

/// Top-level navigation destination shared by Desktop Sidebar and Mobile Bar.
class NavDestination {
  const NavDestination({
    required this.index,
    required this.label,
    required this.icon,
  });

  final int index;
  final String label;
  final VixoIconPair icon;

  static List<NavDestination> all(AppStrings strings) => [
        NavDestination(
          index: 0,
          label: strings.navHome,
          icon: VixoIcons.home,
        ),
        NavDestination(
          index: 1,
          label: strings.navCatalog,
          icon: VixoIcons.catalog,
        ),
        NavDestination(
          index: 2,
          label: strings.navLibrary,
          icon: VixoIcons.library,
        ),
        NavDestination(
          index: 3,
          label: strings.navMore,
          icon: VixoIcons.more,
        ),
        NavDestination(
          index: 4,
          label: strings.navProfile,
          icon: VixoIcons.profile,
        ),
      ];
}
