import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/icons/vixo_icons.dart';
import '../../../../core/models/media_models.dart';
import '../../../../core/theme/vixo_colors.dart';
import '../../../../core/theme/vixo_spacing.dart';
import '../../../../core/theme/vixo_typography.dart';
import '../../../../core/widgets/vixo_network_image.dart';

/// Fullscreen AMOLED lightbox viewer for Title stills ("Кадры"):
/// - Pinch-to-zoom (1× .. 4×) & double-tap zoom via InteractiveViewer.
/// - Swipe or keyboard Left/Right arrows to switch stills (disabled while zoomed).
/// - Escape or top-right close button to dismiss.
Future<void> showStillsViewer(
  BuildContext context, {
  required List<ImagePair> stills,
  required int initialIndex,
}) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, animation, secondaryAnimation) =>
          _StillsViewerPage(
        stills: stills,
        initialIndex: initialIndex.clamp(0, stills.length - 1),
      ),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    ),
  );
}

class _StillsViewerPage extends StatefulWidget {
  const _StillsViewerPage({
    required this.stills,
    required this.initialIndex,
  });

  final List<ImagePair> stills;
  final int initialIndex;

  @override
  State<_StillsViewerPage> createState() => _StillsViewerPageState();
}

class _StillsViewerPageState extends State<_StillsViewerPage> {
  late final PageController _pageController;
  final FocusNode _focusNode = FocusNode();
  late int _currentIndex;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.stills.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  KeyEventResult _handleKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }
    if (!_isZoomed) {
      if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _goTo(_currentIndex + 1);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _goTo(_currentIndex - 1);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;
    final total = widget.stills.length;

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKey,
      child: Material(
        color: VixoColors.background,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Swipeable & zoomable stills
            PageView.builder(
              controller: _pageController,
              physics: _isZoomed
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              itemCount: total,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                  _isZoomed = false;
                });
              },
              itemBuilder: (context, index) {
                return _ZoomableStill(
                  image: widget.stills[index],
                  onZoomChanged: (zoomed) {
                    if (_isZoomed != zoomed) {
                      setState(() => _isZoomed = zoomed);
                    }
                  },
                );
              },
            ),

            // Top bar: counter left + close button right
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isDesktop ? 28 : 16,
                    isDesktop ? 20 : 12,
                    isDesktop ? 28 : 16,
                    12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: VixoColors.surfaceElevated.withValues(
                            alpha: 0.72,
                          ),
                          borderRadius: BorderRadius.circular(
                            VixoSpacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          '${_currentIndex + 1} / $total',
                          style: VixoTypography.bodySmall.copyWith(
                            color: VixoColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      _ViewerCircleButton(
                        onTap: () => Navigator.of(context).pop(),
                        child: Text(
                          '✕',
                          style: VixoTypography.bodySmall.copyWith(
                            color: VixoColors.textPrimary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Desktop prev / next arrows when not zoomed
            if (isDesktop && !_isZoomed && total > 1) ...[
              if (_currentIndex > 0)
                Positioned(
                  left: 24,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _ViewerCircleButton(
                      size: 44,
                      onTap: () => _goTo(_currentIndex - 1),
                      child: const Padding(
                        padding: EdgeInsets.only(right: 1.5),
                        child: VixoIcon(
                          VixoIcons.chevronLeft,
                          size: 20,
                          color: VixoColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              if (_currentIndex < total - 1)
                Positioned(
                  right: 24,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _ViewerCircleButton(
                      size: 44,
                      onTap: () => _goTo(_currentIndex + 1),
                      child: const Padding(
                        padding: EdgeInsets.only(left: 1.5),
                        child: RotatedBox(
                          quarterTurns: 2,
                          child: VixoIcon(
                            VixoIcons.chevronLeft,
                            size: 20,
                            color: VixoColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ZoomableStill extends StatefulWidget {
  const _ZoomableStill({
    required this.image,
    required this.onZoomChanged,
  });

  final ImagePair image;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomableStill> createState() => _ZoomableStillState();
}

class _ZoomableStillState extends State<_ZoomableStill>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformController =
      TransformationController();
  late final AnimationController _animController;
  Animation<Matrix4>? _matrixAnim;
  TapDownDetails? _doubleTapDetails;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        if (_matrixAnim != null) {
          _transformController.value = _matrixAnim!.value;
        }
      });
  }

  @override
  void dispose() {
    _animController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    final currentScale = _transformController.value.getMaxScaleOnAxis();
    final Matrix4 target;

    if (currentScale > 1.05) {
      target = Matrix4.identity();
      widget.onZoomChanged(false);
    } else {
      const scale = 2.5;
      final tap = _doubleTapDetails?.localPosition ?? Offset.zero;
      target = Matrix4.identity()
        ..translateByDouble(-tap.dx * (scale - 1), -tap.dy * (scale - 1), 0, 1)
        ..scaleByDouble(scale, scale, 1, 1);
      widget.onZoomChanged(true);
    }

    _matrixAnim = Matrix4Tween(
      begin: _transformController.value,
      end: target,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController
      ..reset()
      ..forward();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => _doubleTapDetails = details,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _transformController,
        minScale: 1.0,
        maxScale: 4.0,
        panEnabled: true,
        scaleEnabled: true,
        onInteractionEnd: (_) {
          final scale = _transformController.value.getMaxScaleOnAxis();
          widget.onZoomChanged(scale > 1.05);
        },
        child: Center(
          child: VixoNetworkImage(
            image: widget.image,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

class _ViewerCircleButton extends StatefulWidget {
  const _ViewerCircleButton({
    required this.onTap,
    required this.child,
    this.size = 38,
  });

  final VoidCallback onTap;
  final Widget child;
  final double size;

  @override
  State<_ViewerCircleButton> createState() => _ViewerCircleButtonState();
}

class _ViewerCircleButtonState extends State<_ViewerCircleButton> {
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
          ),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}
