import 'package:flutter/material.dart';

import '../theme/vixo_colors.dart';

/// Subtle monochrome AMOLED shimmer box (zero drop shadows, restrained contrast).
/// Animates smoothly while visible and disposes cleanly once replaced by content.
class VixoShimmerBox extends StatefulWidget {
  const VixoShimmerBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = BorderRadius.zero,
    this.baseColor = VixoColors.surface,
    this.highlightColor = const Color(0xFF1D1D22),
  });

  final double? width;
  final double? height;
  final BorderRadiusGeometry borderRadius;
  final Color baseColor;
  final Color highlightColor;

  @override
  State<VixoShimmerBox> createState() => _VixoShimmerBoxState();
}

class _VixoShimmerBoxState extends State<VixoShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final slide = (_controller.value * 2.4) - 1.2;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(slide - 0.8, -0.2),
              end: Alignment(slide + 0.8, 0.2),
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}
