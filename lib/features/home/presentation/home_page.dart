import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/api/vixo_api_client.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/media_models.dart';
import '../../../core/settings/vixo_settings.dart';
import '../../../core/theme/vixo_colors.dart';
import '../../../core/theme/vixo_spacing.dart';
import '../../../core/theme/vixo_typography.dart';
import '../../../core/utils/image_color_extractor.dart';
import '../../../core/widgets/vixo_buttons.dart';
import '../../../core/widgets/vixo_hero_slider.dart';
import '../../../core/widgets/vixo_network_image.dart';
import '../../../core/widgets/vixo_poster_card.dart';
import '../../../core/widgets/vixo_poster_row.dart';
import '../../../core/widgets/vixo_shimmer.dart';

/// Live Home page powered by a single GET /v1/home request:
/// - 5-slide 16:9 Hero Slider (weekly trending sorted by rating & vote count)
/// - Row 1: Фильмы (now playing sorted by rating & vote count)
/// - Row 2: Сериалы (airing/trending TV sorted by rating & vote count)
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  HomeFeedData? _data;
  bool _loading = true;
  String? _error;
  late String _loadedLang;

  final Map<int, Color> _heroColors = {};
  int _activeHeroIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadedLang = VixoSettings.instance.lang;
    VixoSettings.instance.addListener(_onSettingsChanged);
    _load();
  }

  @override
  void dispose() {
    VixoSettings.instance.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (VixoSettings.instance.lang != _loadedLang) {
      _loadedLang = VixoSettings.instance.lang;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _heroColors.clear();
      _activeHeroIndex = 0;
    });

    try {
      final result = await VixoApiClient.instance.fetchHome(
        lang: VixoSettings.instance.lang,
      );
      if (!mounted) return;
      setState(() {
        _data = result;
        _loading = false;
      });
      _extractHeroColors(result.hero);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _extractHeroColors(List<HeroSlideItem> slides) async {
    if (slides.isEmpty) return;

    // Extract 1st slide first so ambient glow fades in immediately.
    final firstColor = await ImageColorExtractor.extract(slides.first.backdrop);
    if (!mounted) return;
    if (firstColor != null) {
      setState(() => _heroColors[0] = firstColor);
    }

    // Pre-extract remaining slides in parallel for instant smooth transitions.
    if (slides.length > 1) {
      await Future.wait([
        for (var i = 1; i < slides.length; i++)
          ImageColorExtractor.extract(slides[i].backdrop).then((color) {
            if (!mounted || color == null) return;
            setState(() => _heroColors[i] = color);
          }),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;
    final horizontalPad = isDesktop ? 20.0 : 16.0;
    final cardWidth = isDesktop ? 152.0 : 124.0;
    final topSafe = MediaQuery.paddingOf(context).top;
    final ambientColor = _heroColors[_activeHeroIndex] ?? _heroColors[0];

    return ColoredBox(
      color: Colors.transparent,
      child: ListView(
        padding: const EdgeInsets.only(bottom: VixoSpacing.xxl),
        children: [
          // Top hero zone with smooth dominant-color ambient gradient fading to transparent
          Stack(
            children: [
              Positioned.fill(
                child: _AmbientHeroBackdrop(color: ambientColor),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: topSafe + (isDesktop ? 14 : VixoSpacing.md)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                    child: Align(
                      alignment:
                          isDesktop ? Alignment.centerLeft : Alignment.center,
                      child: Text(
                        strings.navHome,
                        style: VixoTypography.heading,
                      ),
                    ),
                  ),
                  const SizedBox(height: VixoSpacing.md),
                  if (_loading)
                    _HomeHeroSkeleton(isDesktop: isDesktop)
                  else if (_error != null || _data == null)
                    _HomeErrorView(
                      horizontalPad: horizontalPad,
                      onRetry: _load,
                    )
                  else if (_data!.hero.isNotEmpty)
                    VixoHeroSlider(
                      onPageChanged: (index) {
                        if (_activeHeroIndex != index) {
                          setState(() => _activeHeroIndex = index);
                        }
                      },
                      slides: [
                        for (final item in _data!.hero)
                          VixoHeroSlide(
                            backdrop: VixoNetworkImage(
                              image: item.backdrop,
                              fit: BoxFit.cover,
                            ),
                            logo: _HeroTitleLogo(
                              item: item,
                              isDesktop: isDesktop,
                            ),
                            onTap: () => context.push(
                              AppRoutes.titlePath(item.type, item.ids.tmdb),
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: VixoSpacing.xl),
                ],
              ),
            ],
          ),
          if (_loading)
            _HomeRowsSkeleton(
              horizontalPad: horizontalPad,
              cardWidth: cardWidth,
            )
          else if (_error == null && _data != null)
            _HomeRows(
              data: _data!,
              horizontalPad: horizontalPad,
              cardWidth: cardWidth,
            ),
        ],
      ),
    );
  }
}

class _AmbientHeroBackdrop extends StatelessWidget {
  const _AmbientHeroBackdrop({required this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final target = color ?? Colors.transparent;

    return IgnorePointer(
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: target),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, animatedColor, _) {
          final c = animatedColor ?? Colors.transparent;
          if (c.a <= 0.005) return const SizedBox.shrink();

          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.38, 0.76, 1.0],
                colors: [
                  c.withValues(alpha: c.a * 0.44),
                  c.withValues(alpha: c.a * 0.24),
                  c.withValues(alpha: c.a * 0.07),
                  Colors.transparent,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HomeRows extends StatelessWidget {
  const _HomeRows({
    required this.data,
    required this.horizontalPad,
    required this.cardWidth,
  });

  final HomeFeedData data;
  final double horizontalPad;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [

        if (data.movies.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: Text(
              AppStrings.of(context).movies,
              style: VixoTypography.subheading,
            ),
          ),
          const SizedBox(height: VixoSpacing.sm),
          VixoPosterRow(
            itemCount: data.movies.length,
            cardWidth: cardWidth,
            horizontalPadding: horizontalPad,
            gap: VixoSpacing.sm,
            itemBuilder: (context, index) {
              final movie = data.movies[index];
              return VixoPosterCard(
                title: movie.title,
                width: cardWidth,
                artwork: VixoNetworkImage(
                  image: movie.poster,
                  fit: BoxFit.cover,
                  errorFallback: VixoPosterFallback(title: movie.title),
                ),
                onTap: () => context.push(
                  AppRoutes.titlePath(movie.type, movie.ids.tmdb),
                ),
              );
            },
          ),
          const SizedBox(height: VixoSpacing.xl),
        ],

        if (data.tv.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: Text(
              AppStrings.of(context).tvShows,
              style: VixoTypography.subheading,
            ),
          ),
          const SizedBox(height: VixoSpacing.sm),
          VixoPosterRow(
            itemCount: data.tv.length,
            cardWidth: cardWidth,
            horizontalPadding: horizontalPad,
            gap: VixoSpacing.sm,
            itemBuilder: (context, index) {
              final show = data.tv[index];
              return VixoPosterCard(
                title: show.title,
                width: cardWidth,
                artwork: VixoNetworkImage(
                  image: show.poster,
                  fit: BoxFit.cover,
                  errorFallback: VixoPosterFallback(title: show.title),
                ),
                onTap: () => context.push(
                  AppRoutes.titlePath(show.type, show.ids.tmdb),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _HeroTitleLogo extends StatelessWidget {
  const _HeroTitleLogo({
    required this.item,
    required this.isDesktop,
  });

  final HeroSlideItem item;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final fallbackText = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isDesktop ? 420 : 280),
      child: Text(
        item.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: isDesktop ? TextAlign.left : TextAlign.center,
        style: VixoTypography.display.copyWith(
          fontSize: isDesktop ? 34 : 24,
          fontWeight: FontWeight.w800,
          height: 1.1,
        ),
      ),
    );

    if (item.logo == null) return fallbackText;

    final showSubtitle = VixoSettings.instance.lang == 'ru' &&
        item.logoLang != 'ru' &&
        item.title.isNotEmpty;

    final logoWidget = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: isDesktop ? 360 : 250,
        maxHeight: isDesktop ? 120 : 72,
      ),
      child: VixoNetworkImage(
        image: item.logo,
        fit: BoxFit.contain,
        alignment: isDesktop ? Alignment.centerLeft : Alignment.center,
        placeholder: Align(
          alignment: isDesktop ? Alignment.centerLeft : Alignment.center,
          child: VixoShimmerBox(
            width: isDesktop ? 220 : 160,
            height: isDesktop ? 42 : 30,
            borderRadius: BorderRadius.circular(VixoSpacing.radiusSm),
            baseColor: VixoColors.surfaceElevated,
            highlightColor: const Color(0xFF26262B),
          ),
        ),
        errorFallback: fallbackText,
      ),
    );

    if (!showSubtitle) return logoWidget;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          isDesktop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        logoWidget,
        const SizedBox(height: 8),
        Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: isDesktop ? TextAlign.left : TextAlign.center,
          style: VixoTypography.subheading.copyWith(
            fontSize: isDesktop ? 17 : 15,
            color: Colors.white.withValues(alpha: 0.88),
          ),
        ),
      ],
    );
  }
}

class _HomeHeroSkeleton extends StatelessWidget {
  const _HomeHeroSkeleton({required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(VixoSpacing.radiusMedia);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const fraction = 0.92;
            final gap = isDesktop ? 12.0 : 10.0;
            final slideW = constraints.maxWidth * fraction - gap;
            final topH = slideW / (16 / 9);
            final h = isDesktop ? topH.clamp(240.0, 460.0) : topH * 1.54;
            final sideOffset = (constraints.maxWidth - slideW) / 2;

            return SizedBox(
              height: h,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  // Peeking left shimmer card
                  Positioned(
                    left: sideOffset - slideW - gap,
                    width: slideW,
                    top: 0,
                    bottom: 0,
                    child: ClipRRect(
                      borderRadius: radius,
                      child: const ColoredBox(color: VixoColors.surface),
                    ),
                  ),
                  // Center active shimmer card
                  Positioned(
                    left: sideOffset,
                    width: slideW,
                    top: 0,
                    bottom: 0,
                    child: ClipRRect(
                      borderRadius: radius,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          const VixoShimmerBox(),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop
                                  ? VixoSpacing.xl
                                  : VixoSpacing.md,
                              vertical: isDesktop
                                  ? VixoSpacing.lg
                                  : VixoSpacing.md,
                            ),
                            child: Align(
                              alignment: isDesktop
                                  ? Alignment.centerLeft
                                  : Alignment.bottomCenter,
                              child: VixoShimmerBox(
                                width: isDesktop ? 240 : 170,
                                height: isDesktop ? 44 : 32,
                                borderRadius: BorderRadius.circular(
                                  VixoSpacing.radiusSm,
                                ),
                                baseColor: VixoColors.surfaceElevated,
                                highlightColor: const Color(0xFF26262B),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: radius,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.10),
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Peeking right shimmer card
                  Positioned(
                    left: sideOffset + slideW + gap,
                    width: slideW,
                    top: 0,
                    bottom: 0,
                    child: ClipRRect(
                      borderRadius: radius,
                      child: const ColoredBox(color: VixoColors.surface),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: VixoSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 5; i++)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 4,
                ),
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(
                      alpha: i == 0 ? 0.35 : 0.14,
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HomeRowsSkeleton extends StatelessWidget {
  const _HomeRowsSkeleton({
    required this.horizontalPad,
    required this.cardWidth,
  });

  final double horizontalPad;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Row 1 skeleton: Фильмы
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          child: Text(
            AppStrings.of(context).movies,
            style: VixoTypography.subheading,
          ),
        ),
        const SizedBox(height: VixoSpacing.sm),
        _SkeletonPosterRow(
          cardWidth: cardWidth,
          horizontalPad: horizontalPad,
        ),
        const SizedBox(height: VixoSpacing.xl),

        // Row 2 skeleton: Сериалы
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          child: Text(
            AppStrings.of(context).tvShows,
            style: VixoTypography.subheading,
          ),
        ),
        const SizedBox(height: VixoSpacing.sm),
        _SkeletonPosterRow(
          cardWidth: cardWidth,
          horizontalPad: horizontalPad,
        ),
      ],
    );
  }
}

class _SkeletonPosterRow extends StatelessWidget {
  const _SkeletonPosterRow({
    required this.cardWidth,
    required this.horizontalPad,
  });

  final double cardWidth;
  final double horizontalPad;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(VixoSpacing.radiusMedia);

    return VixoPosterRow(
      itemCount: 10,
      cardWidth: cardWidth,
      horizontalPadding: horizontalPad,
      gap: VixoSpacing.sm,
      itemBuilder: (context, _) => SizedBox(
        width: cardWidth,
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
                    const VixoShimmerBox(),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: VixoSpacing.xs),
            VixoShimmerBox(
              width: cardWidth * 0.72,
              height: 12,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeErrorView extends StatelessWidget {
  const _HomeErrorView({
    required this.horizontalPad,
    required this.onRetry,
  });

  final double horizontalPad;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPad,
        vertical: VixoSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppStrings.of(context).failedToLoad,
            style: VixoTypography.subheading,
          ),
          const SizedBox(height: VixoSpacing.sm),
          VixoPrimaryButton(
            label: AppStrings.of(context).retry,
            onTap: onRetry,
          ),
        ],
      ),
    );
  }
}
