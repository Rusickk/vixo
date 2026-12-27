import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/api/vixo_api_client.dart';
import '../../../../core/icons/vixo_icons.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/models/media_models.dart';
import '../../../../core/models/title_details_models.dart';
import '../../../../core/theme/vixo_colors.dart';
import '../../../../core/theme/vixo_spacing.dart';
import '../../../../core/theme/vixo_typography.dart';
import '../../../../core/widgets/vixo_bottom_sheet.dart';
import '../../../../core/widgets/vixo_network_image.dart';
import '../../../../core/widgets/vixo_shimmer.dart';

/// Opens a native Material 3 style bottom sheet that loads direct Kinopoisk
/// HLS (.m3u8) trailers from Vixo API (`/v1/trailers/:type/:id`), grouped by
/// top category pills ("Трейлеры", "Тизеры", "Остальное").
Future<void> showTrailersSheet(
  BuildContext context, {
  required String mediaType,
  required int tmdbId,
  required String mediaTitle,
  String? imdbId,
  int? year,
  List<TitleTrailer> fallbackTrailers = const [],
}) {
  final strings = AppStrings.of(context);

  return showVixoBottomSheet<void>(
    context: context,
    title: strings.trailers,
    scrollable: true,
    builder: (sheetCtx, scrollController) {
      return _TrailersSheetContent(
        mediaType: mediaType,
        tmdbId: tmdbId,
        mediaTitle: mediaTitle,
        imdbId: imdbId,
        year: year,
        fallbackTrailers: fallbackTrailers,
        scrollController: scrollController,
        onSelect: (trailer) {
          Navigator.of(sheetCtx).pop();
          final title = trailer.name.isNotEmpty ? trailer.name : mediaTitle;
          if (trailer.streamUrl != null && trailer.streamUrl!.isNotEmpty) {
            context.push(
              AppRoutes.playerPath(
                trailer.streamUrl!,
                title: title,
                subtitle: mediaTitle,
              ),
            );
          } else if (trailer.key.isNotEmpty) {
            context.push(
              AppRoutes.youtubePlayerPath(
                trailer.key,
                title: title,
                subtitle: mediaTitle,
              ),
            );
          }
        },
      );
    },
  );
}

class _VideoCategory {
  const _VideoCategory({
    required this.label,
    required this.items,
  });

  final String label;
  final List<TitleTrailer> items;
}

class _TrailersSheetContent extends StatefulWidget {
  const _TrailersSheetContent({
    required this.mediaType,
    required this.tmdbId,
    required this.mediaTitle,
    required this.imdbId,
    required this.year,
    required this.fallbackTrailers,
    required this.scrollController,
    required this.onSelect,
  });

  final String mediaType;
  final int tmdbId;
  final String mediaTitle;
  final String? imdbId;
  final int? year;
  final List<TitleTrailer> fallbackTrailers;
  final ScrollController scrollController;
  final ValueChanged<TitleTrailer> onSelect;

  @override
  State<_TrailersSheetContent> createState() => _TrailersSheetContentState();
}

class _TrailersSheetContentState extends State<_TrailersSheetContent> {
  List<TitleTrailer> _items = const [];
  bool _loading = true;
  int _selectedCategory = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final kpTrailers = await VixoApiClient.instance.fetchTrailers(
        type: widget.mediaType,
        id: widget.tmdbId,
        imdbId: widget.imdbId,
        title: widget.mediaTitle,
        year: widget.year,
      );
      if (!mounted) return;
      setState(() {
        _items = kpTrailers.isNotEmpty ? kpTrailers : widget.fallbackTrailers;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _items = widget.fallbackTrailers;
        _loading = false;
      });
    }
  }

  List<_VideoCategory> _buildCategories(AppStrings strings) {
    final trailers = <TitleTrailer>[];
    final teasers = <TitleTrailer>[];
    final other = <TitleTrailer>[];

    for (final v in _items) {
      final t = v.type.toLowerCase();
      if (t == 'trailer') {
        trailers.add(v);
      } else if (t == 'teaser') {
        teasers.add(v);
      } else {
        other.add(v);
      }
    }

    return [
      if (trailers.isNotEmpty)
        _VideoCategory(label: strings.trailers, items: trailers),
      if (teasers.isNotEmpty)
        _VideoCategory(label: strings.teasers, items: teasers),
      if (other.isNotEmpty)
        _VideoCategory(label: strings.otherVideos, items: other),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    if (_loading) {
      return Padding(
        padding: const EdgeInsets.only(bottom: VixoSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: VixoSpacing.md,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    VixoShimmerBox(
                      width: 112,
                      height: 63,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          VixoShimmerBox(
                            width: double.infinity,
                            height: 14,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          const SizedBox(height: 8),
                          VixoShimmerBox(
                            width: 120,
                            height: 12,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    final categories = _buildCategories(strings);
    if (categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Text(
          strings.nothingFound,
          textAlign: TextAlign.center,
          style: VixoTypography.bodySmall,
        ),
      );
    }

    final safeIndex = _selectedCategory.clamp(0, categories.length - 1);
    final activeItems = categories[safeIndex].items;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (categories.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              VixoSpacing.md,
              2,
              VixoSpacing.md,
              12,
            ),
            child: Row(
              children: [
                for (var i = 0; i < categories.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _CategoryPill(
                    label:
                        '${categories[i].label} · ${categories[i].items.length}',
                    selected: i == safeIndex,
                    onTap: () => setState(() => _selectedCategory = i),
                  ),
                ],
              ],
            ),
          ),
        Flexible(
          child: ListView.separated(
            controller: widget.scrollController,
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: VixoSpacing.lg),
            itemCount: activeItems.length,
            separatorBuilder: (_, _) => Divider(
              height: 1,
              thickness: 1,
              color: Colors.white.withValues(alpha: 0.08),
            ),
            itemBuilder: (ctx, index) {
              final trailer = activeItems[index];
              return _TrailerRow(
                trailer: trailer,
                onTap: () => widget.onSelect(trailer),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryPill extends StatefulWidget {
  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_CategoryPill> createState() => _CategoryPillState();
}

class _CategoryPillState extends State<_CategoryPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: widget.selected
                ? VixoColors.textPrimary
                : _hovered
                    ? const Color(0xFF26262B).withValues(alpha: 0.86)
                    : VixoColors.surfaceElevated.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(VixoSpacing.radiusPill),
          ),
          child: Text(
            widget.label,
            style: VixoTypography.bodySmall.copyWith(
              color: widget.selected
                  ? VixoColors.background
                  : VixoColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrailerRow extends StatefulWidget {
  const _TrailerRow({
    required this.trailer,
    required this.onTap,
  });

  final TitleTrailer trailer;
  final VoidCallback onTap;

  @override
  State<_TrailerRow> createState() => _TrailerRowState();
}

class _TrailerRowState extends State<_TrailerRow> {
  bool _hovered = false;
  bool _pressed = false;

  String _formatDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final trailer = widget.trailer;

    final Color background;
    if (_pressed) {
      background = Colors.white.withValues(alpha: 0.08);
    } else if (_hovered) {
      background = Colors.white.withValues(alpha: 0.04);
    } else {
      background = Colors.transparent;
    }

    final ImagePair? thumb = trailer.thumbnail ??
        (trailer.streamUrl == null && trailer.key.isNotEmpty
            ? ImagePair(
                direct: 'https://i.ytimg.com/vi/${trailer.key}/hqdefault.jpg',
                proxy:
                    'https://wsrv.nl/?url=${Uri.encodeComponent('https://i.ytimg.com/vi/${trailer.key}/hqdefault.jpg')}&output=webp&q=85',
              )
            : null);

    final metaParts = <String>[
      if (trailer.type.toLowerCase() != 'other')
        strings.localizeTrailerType(trailer.type),
      if (trailer.duration != null && trailer.duration! > 0)
        _formatDuration(trailer.duration!),
      if (trailer.streamUrl == null &&
          trailer.lang != null &&
          trailer.lang!.isNotEmpty)
        trailer.lang!.toUpperCase(),
    ];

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
          padding: const EdgeInsets.symmetric(
            horizontal: VixoSpacing.md,
            vertical: 12,
          ),
          color: background,
          child: Row(
            children: [
              SizedBox(
                width: 112,
                height: 63,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      VixoNetworkImage(
                        image: thumb,
                        fit: BoxFit.cover,
                        errorFallback: ColoredBox(
                          color: Colors.black.withValues(alpha: 0.4),
                        ),
                      ),
                      ColoredBox(
                        color: Colors.black.withValues(alpha: 0.22),
                      ),
                      Center(
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: VixoIcon(
                              VixoIcons.play,
                              size: 14,
                              color: VixoColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trailer.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: VixoTypography.body.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                    if (metaParts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        metaParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VixoTypography.caption.copyWith(
                          color: VixoColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
