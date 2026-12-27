import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/vixo_colors.dart';
import '../theme/vixo_spacing.dart';
import '../theme/vixo_typography.dart';

/// Native Android Material 3 (Jetpack Compose) style Modal Bottom Sheet:
/// - Material 3 Emphasized Decelerate (380ms) open / Emphasized Accelerate (240ms) close.
/// - 28dp top corner radius, flush to the bottom edge, zero outer border.
/// - Live drag-to-dismiss with rubber-band upward resistance, velocity fling,
///   spring snap-back, and scrim opacity synced to drag progress.
Future<T?> showVixoBottomSheet<T>({
  required BuildContext context,
  required String title,
  required Widget Function(BuildContext context, ScrollController scrollController)
      builder,
  bool scrollable = false,
  double maxHeightFactor = 0.90,
}) {
  return Navigator.of(context, rootNavigator: true).push<T>(
    _VixoBottomSheetRoute<T>(
      title: title,
      builder: builder,
      scrollable: scrollable,
      maxHeightFactor: maxHeightFactor,
    ),
  );
}

class _VixoBottomSheetRoute<T> extends PopupRoute<T> {
  _VixoBottomSheetRoute({
    required this.title,
    required this.builder,
    required this.scrollable,
    required this.maxHeightFactor,
  });

  final String title;
  final Widget Function(BuildContext context, ScrollController scrollController)
      builder;
  final bool scrollable;
  final double maxHeightFactor;

  @override
  Color? get barrierColor => null; // Drawn dynamically in sync with drag offset

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 240);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _VixoBottomSheetScaffold(
      title: title,
      animation: animation,
      scrollable: scrollable,
      maxHeightFactor: maxHeightFactor,
      builder: builder,
    );
  }
}

class _VixoBottomSheetScaffold extends StatefulWidget {
  const _VixoBottomSheetScaffold({
    required this.title,
    required this.animation,
    required this.scrollable,
    required this.maxHeightFactor,
    required this.builder,
  });

  final String title;
  final Animation<double> animation;
  final bool scrollable;
  final double maxHeightFactor;
  final Widget Function(BuildContext context, ScrollController scrollController)
      builder;

  @override
  State<_VixoBottomSheetScaffold> createState() =>
      _VixoBottomSheetScaffoldState();
}

class _VixoBottomSheetScaffoldState extends State<_VixoBottomSheetScaffold>
    with SingleTickerProviderStateMixin {
  static const Curve _openCurve = Cubic(0.05, 0.7, 0.1, 1.0);
  static const Curve _closeCurve = Cubic(0.3, 0.0, 0.8, 0.15);

  final GlobalKey _sheetKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();

  late final AnimationController _dragAnimController;
  double _dragOffset = 0;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _dragAnimController = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        setState(() => _dragOffset = _dragAnimController.value);
      });
  }

  @override
  void dispose() {
    _dragAnimController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  double get _sheetHeight {
    final box = _sheetKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.size.height ?? 320;
  }

  void _onDragStart(DragStartDetails _) {
    if (_dismissing) return;
    _dragAnimController.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_dismissing) return;
    final delta = details.primaryDelta ?? 0;

    setState(() {
      final next = _dragOffset + delta;
      if (next < 0) {
        // Subtle Android M3 rubber-band upward pull resistance
        _dragOffset = (_dragOffset + delta * 0.18).clamp(-28.0, 0.0);
      } else {
        _dragOffset = next;
      }
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_dismissing) return;
    final velocity = details.primaryVelocity ?? 0;
    final height = _sheetHeight;

    if (velocity > 420 || _dragOffset > height * 0.28) {
      _dismissWithSlide();
      return;
    }

    // Spring snap-back to resting position (0)
    const spring = SpringDescription(mass: 1, stiffness: 520, damping: 36);
    final simulation = SpringSimulation(
      spring,
      _dragOffset,
      0.0,
      velocity / 1000,
    );
    _dragAnimController.animateWith(simulation);
  }

  void _dismissWithSlide() {
    if (_dismissing) return;
    _dismissing = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width >= VixoSpacing.desktopBreakpoint;
    final topPadding = MediaQuery.paddingOf(context).top;
    final maxHeight = (size.height - topPadding - 16) * widget.maxHeightFactor;

    final curved = CurvedAnimation(
      parent: widget.animation,
      curve: _openCurve,
      reverseCurve: _closeCurve,
    );

    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        final routeT = curved.value.clamp(0.0, 1.0);
        final height = _sheetHeight;
        final dragProgress = (_dragOffset / height).clamp(0.0, 1.0);
        final scrimAlpha = 0.62 * routeT * (1.0 - dragProgress);

        return Stack(
          children: [
            // Tap-outside scrim synced with both slide & drag
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _dismissWithSlide,
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: scrimAlpha),
                ),
              ),
            ),

            // Bottom-anchored Material 3 sheet (lifts cleanly above keyboard)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isDesktop ? 520 : double.infinity,
                    maxHeight: maxHeight,
                  ),
                  child: FractionalTranslation(
                    translation: Offset(0, 1.0 - routeT),
                    child: Transform.translate(
                      offset: Offset(0, _dragOffset),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: GestureDetector(
        onVerticalDragStart: _onDragStart,
        onVerticalDragUpdate: _onDragUpdate,
        onVerticalDragEnd: _onDragEnd,
        child: Material(
          key: _sheetKey,
          color: const Color(0xFF121214),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeLeft: isDesktop,
            removeRight: isDesktop,
            child: SafeArea(
              top: false,
              left: !isDesktop,
              right: !isDesktop,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                // Native Android M3 top drag handle
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 10),
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(
                        VixoSpacing.radiusPill,
                      ),
                    ),
                  ),
                ),

                // Centered title + circular close button
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 34),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 44),
                          child: Text(
                            widget.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: VixoTypography.subheading.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: _CloseCircleButton(onTap: _dismissWithSlide),
                        ),
                      ],
                    ),
                  ),
                ),

                // Sheet content
                if (widget.scrollable)
                  Flexible(
                    child: NotificationListener<OverscrollNotification>(
                      onNotification: (notification) {
                        if (notification.overscroll < 0 &&
                            _scrollController.hasClients &&
                            _scrollController.offset <= 0) {
                          setState(() {
                            _dragOffset = (_dragOffset - notification.overscroll)
                                .clamp(0.0, _sheetHeight);
                          });
                        }
                        return false;
                      },
                      child: widget.builder(context, _scrollController),
                    ),
                  )
                else
                  widget.builder(context, _scrollController),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CloseCircleButton extends StatefulWidget {
  const _CloseCircleButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_CloseCircleButton> createState() => _CloseCircleButtonState();
}

class _CloseCircleButtonState extends State<_CloseCircleButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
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
          scale: _pressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _pressed
                  ? const Color(0xFF2E2E34)
                  : (_hovered
                        ? const Color(0xFF26262B)
                        : const Color(0xFF1E1E22)),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '✕',
                style: VixoTypography.bodySmall.copyWith(
                  color: VixoColors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
