import 'package:flutter/material.dart';

import '../theme/vixo_spacing.dart';
import '../theme/vixo_typography.dart';

/// Minimalist media poster card with a symmetrical 12px corner radius,
/// inner translucent 1px border over the artwork, and clean Onest title below.
class VixoPosterCard extends StatefulWidget {
  const VixoPosterCard({
    super.key,
    required this.title,
    required this.artwork,
    this.width = 148,
    this.onTap,
  });

  final String title;
  final Widget artwork;
  final double width;
  final VoidCallback? onTap;

  @override
  State<VixoPosterCard> createState() => _VixoPosterCardState();
}

class _VixoPosterCardState extends State<VixoPosterCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(VixoSpacing.radiusMedia);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          width: widget.width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 2 / 3,
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      widget.artwork,
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        color: _hovered
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.transparent,
                      ),
                      // Symmetrical inner translucent 1px border
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            decoration: BoxDecoration(
                              borderRadius: radius,
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: _hovered ? 0.28 : 0.14,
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
              const SizedBox(height: VixoSpacing.xs),
              Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VixoTypography.cardTitle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
