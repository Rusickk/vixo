import 'package:flutter/material.dart';

import '../icons/vixo_icons.dart';
import '../models/media_models.dart';
import '../settings/vixo_settings.dart';
import '../theme/vixo_colors.dart';
import '../theme/vixo_typography.dart';
import 'vixo_shimmer.dart';

/// Flat AMOLED network image widget with smooth shimmer-to-image cross-fade:
/// - Picks `proxy` or `direct` URL based on [VixoSettings.useImageProxy].
/// - Shows a subtle shimmer (or custom [placeholder]) while loading, then fades
///   the image in smoothly (280ms) and unmounts the shimmer to save GPU.
/// - Automatically falls back to the alternate URL if the primary fails.
class VixoNetworkImage extends StatefulWidget {
  const VixoNetworkImage({
    super.key,
    required this.image,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.placeholder,
    this.errorFallback,
    this.showShimmer = true,
  });

  final ImagePair? image;
  final BoxFit fit;
  final Alignment alignment;
  final Widget? placeholder;
  final Widget? errorFallback;
  final bool showShimmer;

  @override
  State<VixoNetworkImage> createState() => _VixoNetworkImageState();
}

class _VixoNetworkImageState extends State<VixoNetworkImage> {
  bool _usedFallback = false;

  @override
  void didUpdateWidget(covariant VixoNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image?.proxy != widget.image?.proxy ||
        oldWidget.image?.direct != widget.image?.direct) {
      _usedFallback = false;
    }
  }

  Widget _buildPlaceholder() {
    if (widget.placeholder != null) return widget.placeholder!;
    if (!widget.showShimmer) return const ColoredBox(color: VixoColors.surface);
    return const VixoShimmerBox();
  }

  @override
  Widget build(BuildContext context) {
    final pair = widget.image;
    if (pair == null) {
      return widget.errorFallback ?? const ColoredBox(color: VixoColors.surface);
    }

    return ListenableBuilder(
      listenable: VixoSettings.instance,
      builder: (context, _) {
        final useProxy = VixoSettings.instance.useImageProxy;
        final url = _usedFallback
            ? pair.fallback(useProxy: useProxy)
            : pair.primary(useProxy: useProxy);

        return Image.network(
          url,
          key: ValueKey(url),
          fit: widget.fit,
          alignment: widget.alignment,
          filterQuality: FilterQuality.medium,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            final loaded = wasSynchronouslyLoaded || frame != null;
            if (wasSynchronouslyLoaded) return child;

            return Stack(
              fit: StackFit.passthrough,
              alignment: widget.alignment,
              children: [
                if (!loaded) _buildPlaceholder(),
                AnimatedOpacity(
                  opacity: loaded ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  child: child,
                ),
              ],
            );
          },
          errorBuilder: (context, error, stackTrace) {
            if (!_usedFallback) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _usedFallback = true);
              });
              return _buildPlaceholder();
            }
            return widget.errorFallback ??
                const ColoredBox(color: VixoColors.surface);
          },
        );
      },
    );
  }
}

/// Centered person icon fallback when an actor/crew member has no photo.
class VixoPersonFallback extends StatelessWidget {
  const VixoPersonFallback({super.key, this.iconSize = 34});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: VixoColors.surfaceElevated.withValues(alpha: 0.72),
      child: Center(
        child: VixoIcon(
          VixoIcons.profile.linear,
          size: iconSize,
          color: Colors.white.withValues(alpha: 0.34),
        ),
      ),
    );
  }
}

/// Centered translucent title text fallback when a movie/TV/season has no poster.
class VixoPosterFallback extends StatelessWidget {
  const VixoPosterFallback({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: VixoColors.surfaceElevated.withValues(alpha: 0.72),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: VixoTypography.cardTitle.copyWith(
              color: Colors.white.withValues(alpha: 0.42),
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ),
      ),
    );
  }
}
