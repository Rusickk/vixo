import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/vixo_colors.dart';
import '../theme/vixo_spacing.dart';

/// Data model for a single hero banner slide (backdrop + title logo).
class VixoHeroSlide {
  const VixoHeroSlide({
    required this.backdrop,
    required this.logo,
    this.onTap,
  });

  final Widget backdrop;
  final Widget logo;
  final VoidCallback? onTap;
}

/// Peek-style AMOLED 16:9 hero carousel:
/// - Each slide is its own independent rounded card (12px radius + inner 1px border).
/// - Adjacent slides peek in on the left and right edges.
/// - Clicking a peeking side slide smoothly scrolls to it.
/// - Desktop: logo left-center | Mobile: logo bottom-center. Zero shadows.
class VixoHeroSlider extends StatefulWidget {
  const VixoHeroSlider({
    super.key,
    required this.slides,
    this.aspectRatio = 16 / 9,
    this.maxDesktopHeight = 460,
    this.onPageChanged,
  });

  final List<VixoHeroSlide> slides;
  final double aspectRatio;
  final double maxDesktopHeight;
  final ValueChanged<int>? onPageChanged;

  @override
  State<VixoHeroSlider> createState() => _VixoHeroSliderState();
}

class _VixoHeroSliderState extends State<VixoHeroSlider> {
  static const int _loopOriginMultiplier = 1000;

  PageController? _controller;
  double? _lastFraction;
  int _virtualPage = 0;

  int get _count => widget.slides.length;
  int get _current => _count == 0 ? 0 : _virtualPage % _count;

  PageController _controllerFor(double fraction) {
    if (_controller != null && _lastFraction == fraction) {
      return _controller!;
    }
    _controller?.dispose();
    _lastFraction = fraction;
    if (_virtualPage == 0 && _count > 1) {
      _virtualPage = _loopOriginMultiplier * _count;
    }
    _controller = PageController(
      viewportFraction: fraction,
      initialPage: _virtualPage,
    );
    return _controller!;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _goToVirtual(int targetVirtualPage) {
    _controller?.animateToPage(
      targetVirtualPage,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToRealIndex(int targetIndex) {
    if (_count <= 1) return;
    final currentReal = _current;
    var delta = targetIndex - currentReal;
    if (delta > _count / 2) delta -= _count;
    if (delta < -_count / 2) delta += _count;
    _goToVirtual(_virtualPage + delta);
  }

  @override
  Widget build(BuildContext context) {
    if (_count == 0) return const SizedBox.shrink();

    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;
    const viewportFraction = 0.92;
    final slideGap = isDesktop ? 12.0 : 10.0;
    final controller = _controllerFor(viewportFraction);

    return LayoutBuilder(
      builder: (context, constraints) {
        final slideWidth = constraints.maxWidth * viewportFraction - slideGap;
        final topHeight = slideWidth / widget.aspectRatio;
        const mobileMirrorFactor = 0.54;
        final height = isDesktop
            ? topHeight.clamp(240.0, widget.maxDesktopHeight)
            : topHeight * (1 + mobileMirrorFactor);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              height: height,
              child: ScrollConfiguration(
                behavior: const _SliderDragBehavior(),
                child: PageView.builder(
                  controller: controller,
                  clipBehavior: Clip.none,
                  itemCount: _count > 1 ? null : 1,
                  onPageChanged: (index) {
                    setState(() => _virtualPage = index);
                    widget.onPageChanged?.call(index % _count);
                  },
                  itemBuilder: (context, virtualIndex) {
                    final realIndex = virtualIndex % _count;
                    final isActive = virtualIndex == _virtualPage;
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: slideGap / 2),
                      child: _HeroSlideCard(
                        slide: widget.slides[realIndex],
                        isDesktop: isDesktop,
                        isActive: isActive,
                        topImageHeight: topHeight,
                        onTap: isActive
                            ? widget.slides[realIndex].onTap
                            : () => _goToVirtual(virtualIndex),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (_count > 1) ...[
              const SizedBox(height: VixoSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _count; i++)
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _goToRealIndex(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: i == _current
                                  ? VixoColors.textPrimary
                                  : Colors.white.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _HeroSlideCard extends StatelessWidget {
  const _HeroSlideCard({
    required this.slide,
    required this.isDesktop,
    required this.isActive,
    required this.topImageHeight,
    required this.onTap,
  });

  final VixoHeroSlide slide;
  final bool isDesktop;
  final bool isActive;
  final double topImageHeight;
  final VoidCallback? onTap;

  Widget _buildMirroredPhotoStack() {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: VixoColors.surface),
        // Crisp 16:9 top photo
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: topImageHeight,
          child: slide.backdrop,
        ),
        // Vertically mirrored reflection starting right at the bottom edge of the 16:9 photo
        Positioned(
          top: topImageHeight,
          left: 0,
          right: 0,
          height: topImageHeight,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(1, -1, 1),
            child: slide.backdrop,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(VixoSpacing.radiusMedia);

    return MouseRegion(
      cursor: onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (isDesktop) ...[
                ColoredBox(
                  color: VixoColors.surface,
                  child: slide.backdrop,
                ),
                // Subtle monochrome scrim for logo legibility on desktop
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      stops: const [0.0, 0.55, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.72),
                        Colors.black.withValues(alpha: 0.20),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                // Desktop: left-center logo
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: VixoSpacing.xl,
                    vertical: VixoSpacing.lg,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: slide.logo,
                  ),
                ),
              ] else ...[
                // Mobile: sharp 16:9 top + vertically mirrored bottom
                _buildMirroredPhotoStack(),

                // Progressive gradient blur melting the seam smoothly into the mirrored half
                Positioned.fill(
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.44, 0.62, 0.76, 1.0],
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        Color(0xB8000000),
                        Colors.black,
                        Colors.black,
                      ],
                    ).createShader(bounds),
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(
                        sigmaX: 24,
                        sigmaY: 24,
                        tileMode: TileMode.mirror,
                      ),
                      child: _buildMirroredPhotoStack(),
                    ),
                  ),
                ),

                // Soft dark gradient over the blurred reflection for crisp logo legibility
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.48, 0.72, 1.0],
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.32),
                          Colors.black.withValues(alpha: 0.68),
                        ],
                      ),
                    ),
                  ),
                ),

                // Mobile logo centered right inside the blurred mirrored lower zone
                Positioned(
                  top: topImageHeight - 8,
                  bottom: 12,
                  left: VixoSpacing.md,
                  right: VixoSpacing.md,
                  child: Center(child: slide.logo),
                ),
              ],

              // Subtle dim on peeking non-active side slides
              IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  color: isActive
                      ? Colors.transparent
                      : Colors.black.withValues(alpha: 0.42),
                ),
              ),

              // Symmetrical inner translucent 1px border on each individual slide card
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(
                        color: Colors.white.withValues(
                          alpha: isActive ? 0.16 : 0.08,
                        ),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SliderDragBehavior extends MaterialScrollBehavior {
  const _SliderDragBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}
