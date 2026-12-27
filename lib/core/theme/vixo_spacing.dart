/// Spacing, sizing, and corner radius tokens for Vixo.
abstract final class VixoSpacing {
  // Spacing scale (4px base grid)
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  // Corner radii (symmetrical, restrained rounded geometry)
  static const double radiusSm = 8;
  static const double radiusMedia = 12;
  static const double radiusMd = 12;
  static const double radiusLg = 14;
  static const double radiusXl = 18;
  static const double radiusPill = 999;

  // Layout breakpoints & chrome dimensions
  static const double desktopBreakpoint = 768;
  static const double sidebarExpandedWidth = 236;
  static const double sidebarCollapsedWidth = 72;
  static const double mobileBottomBarHeight = 60;
}
