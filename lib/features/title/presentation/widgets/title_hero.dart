import 'package:flutter/material.dart';

import '../../../../core/icons/vixo_icons.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/models/title_details_models.dart';
import '../../../../core/settings/vixo_settings.dart';
import '../../../../core/theme/vixo_colors.dart';
import '../../../../core/theme/vixo_spacing.dart';
import '../../../../core/theme/vixo_typography.dart';
import '../../../../core/widgets/vixo_buttons.dart';
import '../../../../core/widgets/vixo_network_image.dart';
import '../../../../core/widgets/vixo_shimmer.dart';

/// Responsive hero header for the Title details page:
/// - Desktop: full-screen backdrop, bottom + left dark gradient, bottom-left logo + actions.
/// - Mobile: top 16:9 backdrop with smooth bottom fade, left-aligned logo overlapping
///   50% on the poster bottom and 50% on the pure black surface below, followed by actions.
class TitleHero extends StatelessWidget {
  const TitleHero({
    super.key,
    required this.data,
    required this.isDesktop,
    required this.inLibrary,
    required this.onWatch,
    required this.onTrailer,
    required this.onToggleLibrary,
    required this.onDownload,
  });

  final TitleDetailsData data;
  final bool isDesktop;
  final bool inLibrary;
  final VoidCallback onWatch;
  final VoidCallback? onTrailer;
  final VoidCallback onToggleLibrary;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    if (isDesktop) {
      return _DesktopTitleHero(
        data: data,
        inLibrary: inLibrary,
        onWatch: onWatch,
        onTrailer: onTrailer,
        onToggleLibrary: onToggleLibrary,
        onDownload: onDownload,
      );
    }

    return _MobileTitleHero(
      data: data,
      inLibrary: inLibrary,
      onWatch: onWatch,
      onTrailer: onTrailer,
      onToggleLibrary: onToggleLibrary,
      onDownload: onDownload,
    );
  }
}

class _DesktopTitleHero extends StatelessWidget {
  const _DesktopTitleHero({
    required this.data,
    required this.inLibrary,
    required this.onWatch,
    required this.onTrailer,
    required this.onToggleLibrary,
    required this.onDownload,
  });

  final TitleDetailsData data;
  final bool inLibrary;
  final VoidCallback onWatch;
  final VoidCallback? onTrailer;
  final VoidCallback onToggleLibrary;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final heroHeight = screenHeight.clamp(540.0, 960.0);
    final isMica = VixoSettings.instance.isMicaActive;

    Widget heroMedia = Stack(
      fit: StackFit.expand,
      children: [
        VixoNetworkImage(
          image: data.backdrop ?? data.poster,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),

        // Subtle left-to-right dark gradient (keeps center & right artwork vibrant)
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              stops: const [0.0, 0.26, 0.52, 1.0],
              colors: [
                VixoColors.background.withValues(alpha: isMica ? 0.38 : 0.58),
                VixoColors.background.withValues(alpha: isMica ? 0.14 : 0.24),
                Colors.transparent,
                Colors.transparent,
              ],
            ),
          ),
        ),

        // Bottom-to-top dark gradient (AMOLED mode only; Mica dissolves via ShaderMask below)
        if (!isMica)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                stops: const [0.0, 0.22, 0.48, 1.0],
                colors: [
                  VixoColors.background,
                  VixoColors.background.withValues(alpha: 0.64),
                  VixoColors.background.withValues(alpha: 0.08),
                  Colors.transparent,
                ],
              ),
            ),
          ),
      ],
    );

    if (isMica) {
      // Dissolve BOTH backdrop + left scrim seamlessly into transparent Mica (zero bottom seam!)
      heroMedia = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.62, 0.88, 1.0],
          colors: [
            Colors.white,
            Colors.white,
            Color(0x55FFFFFF),
            Colors.transparent,
          ],
        ).createShader(bounds),
        child: heroMedia,
      );
    }

    return SizedBox(
      width: double.infinity,
      height: heroHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          heroMedia,

          // Bottom-left logo + inline ratings/meta line + action buttons
          Positioned(
            left: 36,
            right: 36,
            bottom: 44,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _TitleLogo(
                  data: data,
                  maxWidth: 420,
                  maxHeight: 130,
                  fontSize: 38,
                ),
                const SizedBox(height: VixoSpacing.md),
                _TitleMetaLine(data: data),
                const SizedBox(height: VixoSpacing.lg),
                _TitleActionsRow(
                  inLibrary: inLibrary,
                  hasTrailer: onTrailer != null,
                  onWatch: onWatch,
                  onTrailer: onTrailer,
                  onToggleLibrary: onToggleLibrary,
                  onDownload: onDownload,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileTitleHero extends StatelessWidget {
  const _MobileTitleHero({
    required this.data,
    required this.inLibrary,
    required this.onWatch,
    required this.onTrailer,
    required this.onToggleLibrary,
    required this.onDownload,
  });

  final TitleDetailsData data;
  final bool inLibrary;
  final VoidCallback onWatch;
  final VoidCallback? onTrailer;
  final VoidCallback onToggleLibrary;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    const horizontalPad = 16.0;
    const logoBoxHeight = 72.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final largeBackdrop = VixoSettings.instance.largeMobileBackdrop;
        final screenHeight = MediaQuery.sizeOf(context).height;
        final posterHeight = largeBackdrop
            ? (screenHeight * 0.56).clamp(380.0, 560.0)
            : width / (16 / 9);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Left-aligned logo: 50% over poster bottom, 50% over black
            SizedBox(
              width: width,
              height: posterHeight + (logoBoxHeight / 2),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: posterHeight,
                    child: VixoSettings.instance.isMicaActive
                        ? ShaderMask(
                            blendMode: BlendMode.dstIn,
                            shaderCallback: (bounds) => const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: [0.0, 0.50, 0.84, 1.0],
                              colors: [
                                Colors.white,
                                Colors.white,
                                Color(0x44FFFFFF),
                                Colors.transparent,
                              ],
                            ).createShader(bounds),
                            child: VixoNetworkImage(
                              image: data.backdrop ?? data.poster,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                            ),
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              VixoNetworkImage(
                                image: data.backdrop ?? data.poster,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                              ),
                              // Smooth bottom transition into #000000
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    stops: const [0.0, 0.50, 0.82, 1.0],
                                    colors: [
                                      Colors.transparent,
                                      Colors.transparent,
                                      VixoColors.background.withValues(
                                        alpha: 0.78,
                                      ),
                                      VixoColors.background,
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),

                  // Centered logo: 50% over poster bottom, 50% over black
                  Positioned(
                    left: horizontalPad,
                    right: horizontalPad,
                    top: posterHeight - (logoBoxHeight / 2),
                    height: logoBoxHeight,
                    child: Align(
                      alignment: Alignment.center,
                      child: _TitleLogo(
                        data: data,
                        maxWidth: width * 0.72,
                        maxHeight: logoBoxHeight,
                        fontSize: 26,
                        showSubtitleInside: false,
                        centered: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (_shouldShowTranslatedSubtitle(data)) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: horizontalPad),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    data.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: VixoTypography.subheading.copyWith(
                      color: Colors.white.withValues(alpha: 0.90),
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: VixoSpacing.sm),

            // Centered ratings on first line, year/genres/runtime/age centered below
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: horizontalPad),
              child: SizedBox(
                width: double.infinity,
                child: _TitleMetaLine(
                  data: data,
                  stackedCentered: true,
                ),
              ),
            ),

            const SizedBox(height: VixoSpacing.md),

            // Centered larger circular action buttons (Watch is docked at the bottom on mobile)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: horizontalPad),
              child: Center(
                child: _TitleActionsRow(
                  inLibrary: inLibrary,
                  hasTrailer: onTrailer != null,
                  onWatch: onWatch,
                  onTrailer: onTrailer,
                  onToggleLibrary: onToggleLibrary,
                  onDownload: onDownload,
                  showWatchButton: false,
                  circleSize: 56,
                  circleIconSize: 23,
                  spacing: 16,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

bool _shouldShowTranslatedSubtitle(TitleDetailsData data) {
  return data.logo != null &&
      data.lang == 'ru' &&
      data.logoLang != 'ru' &&
      data.title.isNotEmpty;
}

class _TitleLogo extends StatelessWidget {
  const _TitleLogo({
    required this.data,
    required this.maxWidth,
    required this.maxHeight,
    required this.fontSize,
    this.showSubtitleInside = true,
    this.centered = false,
  });

  final TitleDetailsData data;
  final double maxWidth;
  final double maxHeight;
  final double fontSize;
  final bool showSubtitleInside;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final alignment = centered ? Alignment.center : Alignment.centerLeft;

    final fallback = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Text(
        data.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: VixoTypography.display.copyWith(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1.08,
        ),
      ),
    );

    if (data.logo == null) return fallback;

    final logoWidget = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth,
        maxHeight: maxHeight,
      ),
      child: VixoNetworkImage(
        image: data.logo,
        fit: BoxFit.contain,
        alignment: alignment,
        placeholder: Align(
          alignment: alignment,
          child: VixoShimmerBox(
            width: maxWidth * 0.58,
            height: maxHeight * 0.42,
            borderRadius: BorderRadius.circular(VixoSpacing.radiusSm),
            baseColor: VixoColors.surfaceElevated,
            highlightColor: const Color(0xFF26262B),
          ),
        ),
        errorFallback: fallback,
      ),
    );

    if (!showSubtitleInside || !_shouldShowTranslatedSubtitle(data)) {
      return logoWidget;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        logoWidget,
        const SizedBox(height: 10),
        Text(
          data.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: VixoTypography.subheading.copyWith(
            color: Colors.white.withValues(alpha: 0.90),
          ),
        ),
      ],
    );
  }
}

class _TitleMetaLine extends StatelessWidget {
  const _TitleMetaLine({
    required this.data,
    this.stackedCentered = false,
  });

  final TitleDetailsData data;
  final bool stackedCentered;

  @override
  Widget build(BuildContext context) {
    final ratingWidgets = <Widget>[];

    if (data.ratings.tmdb != null) {
      ratingWidgets.add(
        _RatingBadge(
          brand: 'TMDB',
          score: data.ratings.tmdb!.toStringAsFixed(1),
          brandBg: const Color(0xFF01B4E4),
          brandFg: VixoColors.background,
        ),
      );
    }

    if (data.ratings.imdb != null) {
      ratingWidgets.add(
        _RatingBadge(
          brand: 'IMDb',
          score: data.ratings.imdb!.toStringAsFixed(1),
          brandBg: const Color(0xFFF5C518),
          brandFg: VixoColors.background,
        ),
      );
    }

    final textItems = <String>[];

    if (data.year != null) {
      final yearText =
          data.type == 'tv' && data.endYear != null && data.endYear != data.year
              ? '${data.year}–${data.endYear}'
              : '${data.year}';
      textItems.add(yearText);
    }

    if (data.genres.isNotEmpty) {
      textItems.add(data.genres.take(3).map((g) => g.name).join(', '));
    }

    if (data.runtime != null && data.runtime! > 0) {
      textItems.add(
        AppStrings.of(context).formatRuntime(
          data.runtime!,
          isTv: data.type == 'tv',
        ),
      );
    }

    if (data.ageRating != null && data.ageRating!.isNotEmpty) {
      textItems.add(data.ageRating!);
    }

    if (stackedCentered) {
      final metaWidgets = <Widget>[];
      for (var i = 0; i < textItems.length; i++) {
        if (i > 0) {
          metaWidgets.add(
            Text(
              '·',
              style: VixoTypography.bodySmall.copyWith(
                color: VixoColors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }
        metaWidgets.add(
          Text(
            textItems[i],
            style: VixoTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.84),
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }

      if (ratingWidgets.isEmpty && metaWidgets.isEmpty) {
        return const SizedBox.shrink();
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (ratingWidgets.isNotEmpty)
            Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: ratingWidgets,
            ),
          if (ratingWidgets.isNotEmpty && metaWidgets.isNotEmpty)
            const SizedBox(height: 8),
          if (metaWidgets.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: metaWidgets,
            ),
        ],
      );
    }

    final parts = <Widget>[...ratingWidgets];
    for (var i = 0; i < textItems.length; i++) {
      if (parts.isNotEmpty) {
        parts.add(
          Text(
            '·',
            style: VixoTypography.bodySmall.copyWith(
              color: VixoColors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }
      parts.add(
        Text(
          textItems[i],
          style: VixoTypography.bodySmall.copyWith(
            color: Colors.white.withValues(alpha: 0.84),
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    if (parts.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: parts,
    );
  }
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({
    required this.brand,
    required this.score,
    required this.brandBg,
    required this.brandFg,
  });

  final String brand;
  final String score;
  final Color brandBg;
  final Color brandFg;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: brandBg,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            brand,
            style: VixoTypography.caption.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
              height: 1.1,
              color: brandFg,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          score,
          style: VixoTypography.bodySmall.copyWith(
            color: VixoColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _TitleActionsRow extends StatelessWidget {
  const _TitleActionsRow({
    required this.inLibrary,
    required this.hasTrailer,
    required this.onWatch,
    required this.onTrailer,
    required this.onToggleLibrary,
    required this.onDownload,
    this.showWatchButton = true,
    this.circleSize = 46,
    this.circleIconSize = 20,
    this.spacing = VixoSpacing.sm,
  });

  final bool inLibrary;
  final bool hasTrailer;
  final VoidCallback onWatch;
  final VoidCallback? onTrailer;
  final VoidCallback onToggleLibrary;
  final VoidCallback onDownload;
  final bool showWatchButton;
  final double circleSize;
  final double circleIconSize;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      alignment: showWatchButton ? WrapAlignment.start : WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (showWatchButton)
          VixoPrimaryButton(
            label: strings.watch,
            iconAsset: VixoIcons.play,
            onTap: onWatch,
          ),
        VixoCircleIconButton(
          iconAsset: VixoIcons.trailer,
          tooltip: strings.trailer,
          size: circleSize,
          iconSize: circleIconSize,
          onTap: hasTrailer ? onTrailer : () {},
        ),
        VixoCircleIconButton(
          iconAsset: inLibrary ? VixoIcons.check : VixoIcons.add,
          tooltip: inLibrary ? strings.inList : strings.add,
          active: inLibrary,
          size: circleSize,
          iconSize: circleIconSize,
          onTap: onToggleLibrary,
        ),
        VixoCircleIconButton(
          iconAsset: VixoIcons.download,
          tooltip: strings.download,
          size: circleSize,
          iconSize: circleIconSize,
          onTap: onDownload,
        ),
      ],
    );
  }
}

/// Matching loading skeleton for Desktop & Mobile Title hero.
class TitleHeroSkeleton extends StatelessWidget {
  const TitleHeroSkeleton({super.key, required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    if (isDesktop) {
      final h = MediaQuery.sizeOf(context).height.clamp(540.0, 960.0);
      return SizedBox(
        width: double.infinity,
        height: h,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const VixoShimmerBox(),
            Positioned(
              left: 36,
              bottom: 44,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  VixoShimmerBox(
                    width: 280,
                    height: 54,
                    borderRadius: BorderRadius.circular(VixoSpacing.radiusSm),
                    baseColor: VixoColors.surfaceElevated,
                    highlightColor: const Color(0xFF26262B),
                  ),
                  const SizedBox(height: VixoSpacing.lg),
                  Row(
                    children: [
                      VixoShimmerBox(
                        width: 144,
                        height: 46,
                        borderRadius: BorderRadius.circular(
                          VixoSpacing.radiusPill,
                        ),
                      ),
                      const SizedBox(width: VixoSpacing.sm),
                      for (var i = 0; i < 3; i++) ...[
                        VixoShimmerBox(
                          width: 46,
                          height: 46,
                          borderRadius: BorderRadius.circular(
                            VixoSpacing.radiusPill,
                          ),
                        ),
                        if (i < 2) const SizedBox(width: VixoSpacing.sm),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    const horizontalPad = 16.0;
    const logoBoxHeight = 72.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final posterH = w / (16 / 9);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: w,
              height: posterH + (logoBoxHeight / 2),
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: posterH,
                    child: const VixoShimmerBox(),
                  ),
                  Positioned(
                    left: horizontalPad,
                    top: posterH - (logoBoxHeight / 2) + 14,
                    child: VixoShimmerBox(
                      width: w * 0.52,
                      height: 40,
                      borderRadius: BorderRadius.circular(VixoSpacing.radiusSm),
                      baseColor: VixoColors.surfaceElevated,
                      highlightColor: const Color(0xFF26262B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: VixoSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: horizontalPad),
              child: Row(
                children: [
                  VixoShimmerBox(
                    width: 140,
                    height: 46,
                    borderRadius: BorderRadius.circular(VixoSpacing.radiusPill),
                  ),
                  const SizedBox(width: VixoSpacing.sm),
                  for (var i = 0; i < 3; i++) ...[
                    VixoShimmerBox(
                      width: 46,
                      height: 46,
                      borderRadius: BorderRadius.circular(
                        VixoSpacing.radiusPill,
                      ),
                    ),
                    if (i < 2) const SizedBox(width: VixoSpacing.sm),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
