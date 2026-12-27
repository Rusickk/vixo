import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/platform/window_config.dart';
import '../../../../core/services/vixo_updater.dart';
import '../../../../core/settings/vixo_settings.dart';
import '../../../../core/theme/vixo_spacing.dart';
import '../../../../core/widgets/update_sheet.dart';
import 'widgets/desktop_sidebar.dart';
import 'widgets/mobile_bottom_bar.dart';
import 'widgets/more_menu_sheet.dart';
import 'widgets/nav_destination.dart';
import 'widgets/windows_title_bar.dart';

/// Persistent adaptive application shell wrapping ALL routes (tabs + detail pages):
/// - Desktop (>= 768px): collapsible flat left sidebar + content canvas.
/// - Mobile (< 768px): content canvas + flat bottom navigation bar.
/// - Active tab index is derived strictly from the current route path so detail
///   pages never leave a stale tab highlighted, and returning restores it cleanly.
class VixoShell extends StatefulWidget {
  const VixoShell({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  @override
  State<VixoShell> createState() => _VixoShellState();
}

class _VixoShellState extends State<VixoShell> {
  static bool _startupUpdateChecked = false;
  bool _sidebarCollapsed = false;
  Timer? _startupUpdateTimer;

  @override
  void initState() {
    super.initState();
    if (!_startupUpdateChecked) {
      _startupUpdateChecked = true;
      _startupUpdateTimer = Timer(
        const Duration(seconds: 3),
        _checkStartupUpdate,
      );
    }
  }

  @override
  void dispose() {
    _startupUpdateTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkStartupUpdate() async {
    if (!mounted) return;
    final res = await VixoUpdater.instance.checkForUpdate();
    if (!mounted || !res.hasActionableUpdate) return;
    showVixoUpdateSheet(context, initialResult: res);
  }

  int get _activeIndex {
    return switch (widget.location) {
      AppRoutes.home => 0,
      AppRoutes.catalog => 1,
      AppRoutes.library => 2,
      AppRoutes.profile => 4,
      _ => -1, // Detail / Settings / Dev pages: no tab falsely highlighted
    };
  }

  void _onSelect(int index) {
    // Index 3 ("Ещё") opens the modal action sheet without changing route.
    if (index == 3) {
      showMoreMenuSheet(context, currentLocation: widget.location);
      return;
    }

    final target = switch (index) {
      0 => AppRoutes.home,
      1 => AppRoutes.catalog,
      2 => AppRoutes.library,
      4 => AppRoutes.profile,
      _ => AppRoutes.home,
    };

    if (widget.location == target) return;
    context.go(target);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final destinations = NavDestination.all(strings);
    final currentIndex = _activeIndex;

    return ListenableBuilder(
      listenable: VixoSettings.instance,
      builder: (context, _) {
        final canvas = VixoSettings.instance.canvasColor;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop =
                constraints.maxWidth >= VixoSpacing.desktopBreakpoint;

            final Widget shell;
            if (isDesktop) {
              shell = Scaffold(
                backgroundColor: canvas,
                body: Row(
                  children: [
                    DesktopSidebar(
                      destinations: destinations,
                      currentIndex: currentIndex,
                      collapsed: _sidebarCollapsed,
                      onSelect: _onSelect,
                      onToggleCollapse: () => setState(
                        () => _sidebarCollapsed = !_sidebarCollapsed,
                      ),
                    ),
                    Expanded(child: widget.child),
                  ],
                ),
              );
            } else {
              shell = Scaffold(
                backgroundColor: canvas,
                body: widget.child,
                bottomNavigationBar: MobileBottomBar(
                  destinations: destinations,
                  currentIndex: currentIndex,
                  onSelect: _onSelect,
                ),
              );
            }

            if (!WindowConfig.useCustomTitleBar) {
              return shell;
            }

            return Stack(
              children: [
                shell,
                Positioned(
                  top: 0,
                  left: isDesktop ? 68 : 0,
                  right: 0,
                  child: const WindowsTitleBar(),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
