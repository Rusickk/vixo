import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/api/vixo_api_client.dart';
import '../../../core/icons/vixo_icons.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/media_models.dart';
import '../../../core/settings/vixo_settings.dart';
import '../../../core/theme/vixo_colors.dart';
import '../../../core/theme/vixo_spacing.dart';
import '../../../core/theme/vixo_typography.dart';
import '../../../core/widgets/vixo_buttons.dart';
import '../../../core/widgets/vixo_network_image.dart';
import '../../../core/widgets/vixo_poster_card.dart';
import '../../../core/widgets/vixo_poster_row.dart';
import '../../../core/widgets/vixo_shimmer.dart';

/// Live Catalog / Search screen:
/// - Flat AMOLED search input with 400ms debounce.
/// - Displays 2 horizontal rows matching HomePage: "Фильмы" & "Сериалы".
/// - Smooth monochrome shimmer rows while loading.
class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  Timer? _debounce;
  String _activeQuery = '';
  bool _loading = false;
  String? _error;

  List<MediaCardItem> _movies = const [];
  List<MediaCardItem> _tv = const [];
  int _requestSeq = 0;

  bool get _hasQuery => _activeQuery.length >= 2;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onQueryChanged(String raw) {
    final trimmed = raw.trim();
    _debounce?.cancel();

    if (trimmed.length < 2) {
      setState(() {
        _activeQuery = trimmed;
        _loading = false;
        _error = null;
        _movies = const [];
        _tv = const [];
      });
      return;
    }

    setState(() {
      _activeQuery = trimmed;
      _loading = true;
      _error = null;
    });

    _debounce = Timer(const Duration(milliseconds: 400), () {
      _search(trimmed);
    });
  }

  void _onClear() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _activeQuery = '';
      _loading = false;
      _error = null;
      _movies = const [];
      _tv = const [];
    });
    _focusNode.requestFocus();
  }

  Future<void> _search(String query) async {
    final seq = ++_requestSeq;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final lang = VixoSettings.instance.lang;
      final results = await Future.wait([
        VixoApiClient.instance.searchMedia(
          query: query,
          type: 'movie',
          lang: lang,
        ),
        VixoApiClient.instance.searchMedia(
          query: query,
          type: 'tv',
          lang: lang,
        ),
      ]);

      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _movies = results[0];
        _tv = results[1];
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;
    final horizontalPad = isDesktop ? 20.0 : 16.0;
    final cardWidth = isDesktop ? 152.0 : 124.0;

    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(
            top: isDesktop ? 14 : VixoSpacing.md,
            bottom: VixoSpacing.xxl,
          ),
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              child: Align(
                alignment: isDesktop ? Alignment.centerLeft : Alignment.center,
                child: Text(
                  strings.navCatalog,
                  style: VixoTypography.heading,
                ),
              ),
            ),
            const SizedBox(height: VixoSpacing.md),

            // Search input
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              child: _SearchInput(
                controller: _searchController,
                focusNode: _focusNode,
                focused: _focusNode.hasFocus,
                hasText: _searchController.text.isNotEmpty,
                onChanged: _onQueryChanged,
                onClear: _onClear,
              ),
            ),

            if (_hasQuery) ...[
              const SizedBox(height: VixoSpacing.lg),
              if (_loading)
                _SearchRowsSkeleton(
                  cardWidth: cardWidth,
                  horizontalPad: horizontalPad,
                )
              else if (_error != null)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: VixoSpacing.xxl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        strings.searchFailed,
                        style: VixoTypography.subheading,
                      ),
                      const SizedBox(height: VixoSpacing.sm),
                      VixoPrimaryButton(
                        label: strings.retry,
                        onTap: () => _search(_activeQuery),
                      ),
                    ],
                  ),
                )
              else if (_movies.isEmpty && _tv.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPad,
                    vertical: VixoSpacing.xxl,
                  ),
                  child: Center(
                    child: Text(
                      strings.nothingFound,
                      style: VixoTypography.body.copyWith(
                        color: VixoColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else ...[
                if (_movies.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                    child: Text(
                      strings.movies,
                      style: VixoTypography.subheading,
                    ),
                  ),
                  const SizedBox(height: VixoSpacing.sm),
                  VixoPosterRow(
                    itemCount: _movies.length,
                    cardWidth: cardWidth,
                    horizontalPadding: horizontalPad,
                    gap: VixoSpacing.sm,
                    itemBuilder: (context, index) {
                      final movie = _movies[index];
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
                if (_tv.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                    child: Text(
                      strings.tvShows,
                      style: VixoTypography.subheading,
                    ),
                  ),
                  const SizedBox(height: VixoSpacing.sm),
                  VixoPosterRow(
                    itemCount: _tv.length,
                    cardWidth: cardWidth,
                    horizontalPadding: horizontalPad,
                    gap: VixoSpacing.sm,
                    itemBuilder: (context, index) {
                      final show = _tv[index];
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
            ],
          ],
        ),
      ),
    );
  }
}

class _SearchInput extends StatelessWidget {
  const _SearchInput({
    required this.controller,
    required this.focusNode,
    required this.focused,
    required this.hasText,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool focused;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: VixoSpacing.md),
      decoration: BoxDecoration(
        color: focused
            ? const Color(0xFF26262B).withValues(alpha: 0.86)
            : VixoColors.surfaceElevated.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(VixoSpacing.radiusMedia),
      ),
      child: Row(
        children: [
          VixoIcon(
            VixoIcons.catalog.linear,
            size: 19,
            color: focused ? VixoColors.textPrimary : VixoColors.iconInactive,
          ),
          const SizedBox(width: VixoSpacing.sm),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              cursorColor: VixoColors.textPrimary,
              style: VixoTypography.body,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: AppStrings.of(context).searchHint,
                hintStyle: VixoTypography.body.copyWith(
                  color: VixoColors.textMuted,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (hasText)
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClear,
                child: Padding(
                  padding: const EdgeInsets.only(left: VixoSpacing.xs),
                  child: Text(
                    '✕',
                    style: VixoTypography.bodySmall.copyWith(
                      color: VixoColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchRowsSkeleton extends StatelessWidget {
  const _SearchRowsSkeleton({
    required this.cardWidth,
    required this.horizontalPad,
  });

  final double cardWidth;
  final double horizontalPad;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          child: Text(strings.movies, style: VixoTypography.subheading),
        ),
        const SizedBox(height: VixoSpacing.sm),
        _SkeletonRow(cardWidth: cardWidth, horizontalPad: horizontalPad),
        const SizedBox(height: VixoSpacing.xl),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          child: Text(strings.tvShows, style: VixoTypography.subheading),
        ),
        const SizedBox(height: VixoSpacing.sm),
        _SkeletonRow(cardWidth: cardWidth, horizontalPad: horizontalPad),
      ],
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({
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
