import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/models/media_models.dart';
import '../../../../core/models/title_details_models.dart';
import '../../../../core/theme/vixo_colors.dart';
import '../../../../core/theme/vixo_spacing.dart';
import '../../../../core/theme/vixo_typography.dart';
import '../../../../core/widgets/vixo_network_image.dart';
import '../../../../core/widgets/vixo_poster_card.dart';
import '../../../../core/widgets/vixo_poster_row.dart';
import 'title_details_sheet.dart';
import 'vixo_stills_viewer.dart';

/// Minimalist, non-duplicative info sections below the Title hero:
/// overview, structured details (year, runtime, rating, age, genres, countries,
/// budget/revenue, studios, directors/writers), seasons (for TV), cast, stills,
/// and similar/recommended titles. Zero shadows.
class TitleMetaSections extends StatelessWidget {
  const TitleMetaSections({
    super.key,
    required this.data,
    required this.isDesktop,
    required this.onOpenTitle,
    required this.onOpenPerson,
  });

  final TitleDetailsData data;
  final bool isDesktop;
  final void Function(String type, int id) onOpenTitle;
  final void Function(int personId) onOpenPerson;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final horizontalPad = isDesktop ? 36.0 : 16.0;
    final cardWidth = isDesktop ? 152.0 : 124.0;
    final related = data.recommendations.isNotEmpty
        ? data.recommendations
        : data.similar;
    final infoRows = _buildInfoRows(data, strings);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Overview & Details:
        // - Desktop: full overview + inline borderless details list.
        // - Mobile: 4-line overview fading smoothly into transparency + "Читать дальше"
        //   text button opening the full overview & details bottom sheet.
        if (isDesktop) ...[
          if ((data.overview != null && data.overview!.isNotEmpty) ||
              (data.tagline != null && data.tagline!.isNotEmpty)) ...[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (data.tagline != null && data.tagline!.isNotEmpty) ...[
                      Text(
                        data.tagline!,
                        style: VixoTypography.bodySmall.copyWith(
                          color: VixoColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: VixoSpacing.xs),
                    ],
                    if (data.overview != null && data.overview!.isNotEmpty)
                      Text(
                        data.overview!,
                        style: VixoTypography.body.copyWith(
                          color: Colors.white.withValues(alpha: 0.90),
                          height: 1.55,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: VixoSpacing.xl),
          ],
          if (infoRows.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              child: _MinimalDetailsList(
                rows: infoRows,
                isDesktop: true,
              ),
            ),
            const SizedBox(height: VixoSpacing.xl),
          ],
        ] else if ((data.overview != null && data.overview!.isNotEmpty) ||
            infoRows.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: _MobileOverviewTeaser(
              data: data,
              onOpenSheet: () => showTitleDetailsSheet(context, data: data),
            ),
          ),
          const SizedBox(height: VixoSpacing.xl),
        ],

        // Seasons (TV only)
        if (data.seasons.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: Text(strings.seasons, style: VixoTypography.subheading),
          ),
          const SizedBox(height: VixoSpacing.sm),
          _SeasonsRow(
            seasons: data.seasons,
            horizontalPad: horizontalPad,
            cardWidth: isDesktop ? 140 : 118,
          ),
          const SizedBox(height: VixoSpacing.xl),
        ],

        // Cast & Crew tabbed circular section
        if (data.cast.isNotEmpty ||
            data.directors.isNotEmpty ||
            data.writers.isNotEmpty ||
            data.producers.isNotEmpty ||
            data.composers.isNotEmpty ||
            data.cinematographers.isNotEmpty) ...[
          _PeopleSection(
            data: data,
            horizontalPad: horizontalPad,
            onTapPerson: onOpenPerson,
          ),
          const SizedBox(height: VixoSpacing.xl),
        ],

        // Stills
        if (data.stills.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: Text(strings.stills, style: VixoTypography.subheading),
          ),
          const SizedBox(height: VixoSpacing.sm),
          _StillsRow(
            stills: data.stills,
            horizontalPad: horizontalPad,
            width: isDesktop ? 280 : 220,
          ),
          const SizedBox(height: VixoSpacing.xl),
        ],

        // Collection / Franchise (when movie belongs to a collection)
        if (data.collection != null && data.collection!.parts.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: Text(
              data.collection!.name,
              style: VixoTypography.subheading,
            ),
          ),
          const SizedBox(height: VixoSpacing.sm),
          VixoPosterRow(
            itemCount: data.collection!.parts.length,
            cardWidth: cardWidth,
            horizontalPadding: horizontalPad,
            gap: VixoSpacing.sm,
            itemBuilder: (context, index) {
              final part = data.collection!.parts[index];
              return VixoPosterCard(
                title: part.title,
                width: cardWidth,
                artwork: VixoNetworkImage(
                  image: part.poster,
                  fit: BoxFit.cover,
                  errorFallback: VixoPosterFallback(title: part.title),
                ),
                onTap: () => onOpenTitle(part.type, part.ids.tmdb),
              );
            },
          ),
          const SizedBox(height: VixoSpacing.xl),
        ],

        // Similar / Recommendations
        if (related.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: Text(strings.similar, style: VixoTypography.subheading),
          ),
          const SizedBox(height: VixoSpacing.sm),
          VixoPosterRow(
            itemCount: related.length,
            cardWidth: cardWidth,
            horizontalPadding: horizontalPad,
            gap: VixoSpacing.sm,
            itemBuilder: (context, index) {
              final item = related[index];
              return VixoPosterCard(
                title: item.title,
                width: cardWidth,
                artwork: VixoNetworkImage(
                  image: item.poster,
                  fit: BoxFit.cover,
                  errorFallback: VixoPosterFallback(title: item.title),
                ),
                onTap: () => onOpenTitle(item.type, item.ids.tmdb),
              );
            },
          ),
        ],
      ],
    );
  }

  List<(String, String)> _buildInfoRows(
    TitleDetailsData d,
    AppStrings strings,
  ) {
    final rows = <(String, String)>[];

    if (d.originalTitle != null &&
        d.originalTitle!.isNotEmpty &&
        d.originalTitle != d.title) {
      rows.add((strings.originalTitle, d.originalTitle!));
    }

    if (d.type == 'tv' &&
        (d.seasonsCount ?? 0) > 0 &&
        (d.episodesCount ?? 0) > 0) {
      rows.add(
        (strings.seasonsAndEpisodes, '${d.seasonsCount} / ${d.episodesCount}'),
      );
    }

    if (d.countries.isNotEmpty) {
      rows.add((strings.country, d.countries.map((c) => c.name).join(', ')));
    }

    if (d.budget != null && d.budget! > 0) {
      rows.add((strings.budget, '\$${_formatNumber(d.budget!)}'));
    }

    if (d.revenue != null && d.revenue! > 0) {
      rows.add((strings.revenue, '\$${_formatNumber(d.revenue!)}'));
    }

    if (d.companies.isNotEmpty) {
      rows.add((
        strings.production,
        d.companies.take(4).map((c) => c.name).join(', '),
      ));
    }

    if (d.status != null && d.status!.isNotEmpty) {
      rows.add((strings.status, strings.localizeStatus(d.status!)));
    }

    return rows;
  }

  static String _formatNumber(int value) {
    final str = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      final fromRight = str.length - i;
      if (i > 0 && fromRight % 3 == 0) buf.write(' ');
      buf.write(str[i]);
    }
    return buf.toString();
  }
}

class _MinimalDetailsList extends StatelessWidget {
  const _MinimalDetailsList({
    required this.rows,
    required this.isDesktop,
  });

  final List<(String, String)> rows;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 780),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: isDesktop ? 150 : 124,
                    child: Text(
                      rows[i].$1,
                      style: VixoTypography.bodySmall.copyWith(
                        color: VixoColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: VixoSpacing.md),
                  Expanded(
                    child: Text(
                      rows[i].$2,
                      style: VixoTypography.bodySmall.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1)
              const Divider(height: 1, thickness: 1, color: VixoColors.border),
          ],
        ],
      ),
    );
  }
}

class _PeopleSection extends StatefulWidget {
  const _PeopleSection({
    required this.data,
    required this.horizontalPad,
    required this.onTapPerson,
  });

  final TitleDetailsData data;
  final double horizontalPad;
  final ValueChanged<int> onTapPerson;

  @override
  State<_PeopleSection> createState() => _PeopleSectionState();
}

class _PeopleSectionState extends State<_PeopleSection> {
  int _selectedTab = 0;

  @override
  void didUpdateWidget(covariant _PeopleSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.ids.tmdb != widget.data.ids.tmdb) {
      _selectedTab = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final d = widget.data;

    final tabs = <(String, List<TitlePerson>)>[
      if (d.cast.isNotEmpty) (strings.cast, d.cast),
      if (d.directors.isNotEmpty) (strings.directorsTab, d.directors),
      if (d.writers.isNotEmpty) (strings.writersTab, d.writers),
      if (d.producers.isNotEmpty) (strings.producersTab, d.producers),
      if (d.composers.isNotEmpty) (strings.composersTab, d.composers),
      if (d.cinematographers.isNotEmpty)
        (strings.cinematographersTab, d.cinematographers),
    ];

    if (tabs.isEmpty) return const SizedBox.shrink();
    final safeIndex = _selectedTab.clamp(0, tabs.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: widget.horizontalPad),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++) ...[
                _PeopleTabChip(
                  label: tabs[i].$1,
                  selected: i == safeIndex,
                  onTap: () => setState(() => _selectedTab = i),
                ),
                if (i < tabs.length - 1) const SizedBox(width: VixoSpacing.xs),
              ],
            ],
          ),
        ),
        const SizedBox(height: VixoSpacing.md),
        _CastRow(
          cast: tabs[safeIndex].$2,
          horizontalPad: widget.horizontalPad,
          onTapPerson: widget.onTapPerson,
        ),
      ],
    );
  }
}

class _PeopleTabChip extends StatefulWidget {
  const _PeopleTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_PeopleTabChip> createState() => _PeopleTabChipState();
}

class _PeopleTabChipState extends State<_PeopleTabChip> {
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

class _CastRow extends StatelessWidget {
  const _CastRow({
    required this.cast,
    required this.horizontalPad,
    required this.onTapPerson,
  });

  final List<TitlePerson> cast;
  final double horizontalPad;
  final ValueChanged<int> onTapPerson;

  @override
  Widget build(BuildContext context) {
    const avatarSize = 90.0;

    return SizedBox(
      height: 142,
      child: ScrollConfiguration(
        behavior: const _HorizontalDragBehavior(),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          itemCount: cast.length,
          separatorBuilder: (_, _) => const SizedBox(width: VixoSpacing.md),
          itemBuilder: (context, index) {
            final person = cast[index];
            return MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTapPerson(person.id),
                child: SizedBox(
                  width: avatarSize + 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: avatarSize,
                        height: avatarSize,
                        child: ClipOval(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              VixoNetworkImage(
                                image: person.photo,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                                errorFallback: const VixoPersonFallback(
                                  iconSize: 34,
                                ),
                              ),
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color:
                                            Colors.white.withValues(alpha: 0.14),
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
                      const SizedBox(height: 8),
                      Text(
                        person.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: VixoTypography.caption.copyWith(
                          color: VixoColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (person.role != null && person.role!.isNotEmpty)
                        Text(
                          person.role!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: VixoTypography.caption.copyWith(
                            fontSize: 11,
                            color: VixoColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SeasonsRow extends StatelessWidget {
  const _SeasonsRow({
    required this.seasons,
    required this.horizontalPad,
    required this.cardWidth,
  });

  final List<TitleSeason> seasons;
  final double horizontalPad;
  final double cardWidth;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(VixoSpacing.radiusMedia);
    final rowHeight = (cardWidth * 1.5) + 46;

    return SizedBox(
      height: rowHeight,
      child: ScrollConfiguration(
        behavior: const _HorizontalDragBehavior(),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          itemCount: seasons.length,
          separatorBuilder: (_, _) => const SizedBox(width: VixoSpacing.sm),
          itemBuilder: (context, index) {
            final season = seasons[index];
            return SizedBox(
              width: cardWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 2 / 3,
                    child: ClipRRect(
                      borderRadius: radius,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          VixoNetworkImage(
                            image: season.poster,
                            fit: BoxFit.cover,
                            errorFallback: VixoPosterFallback(
                              title: season.name,
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: radius,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.14),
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
                  const SizedBox(height: 6),
                  Text(
                    season.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VixoTypography.cardTitle,
                  ),
                  if (season.episodeCount > 0)
                    Text(
                      AppStrings.of(context).episodesShort(season.episodeCount),
                      style: VixoTypography.caption,
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StillsRow extends StatelessWidget {
  const _StillsRow({
    required this.stills,
    required this.horizontalPad,
    required this.width,
  });

  final List<ImagePair> stills;
  final double horizontalPad;
  final double width;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(VixoSpacing.radiusMedia);
    final height = width / (16 / 9);

    return SizedBox(
      height: height,
      child: ScrollConfiguration(
        behavior: const _HorizontalDragBehavior(),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: horizontalPad),
          itemCount: stills.length,
          separatorBuilder: (_, _) => const SizedBox(width: VixoSpacing.sm),
          itemBuilder: (context, index) {
            return MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showStillsViewer(
                  context,
                  stills: stills,
                  initialIndex: index,
                ),
                child: SizedBox(
                  width: width,
                  height: height,
                  child: ClipRRect(
                    borderRadius: radius,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        VixoNetworkImage(
                          image: stills[index],
                          fit: BoxFit.cover,
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: radius,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.14),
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
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MobileOverviewTeaser extends StatelessWidget {
  const _MobileOverviewTeaser({
    required this.data,
    required this.onOpenSheet,
  });

  final TitleDetailsData data;
  final VoidCallback onOpenSheet;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final text = data.overview?.trim() ?? '';
    final textStyle = VixoTypography.body.copyWith(
      color: Colors.white.withValues(alpha: 0.90),
      height: 1.5,
    );
    final moreStyle = textStyle.copyWith(
      color: VixoColors.textSecondary,
      fontWeight: FontWeight.w500,
    );
    final lineHeight = (textStyle.fontSize ?? 14) * (textStyle.height ?? 1.5);

    if (text.isEmpty) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpenSheet,
        child: Text(strings.readFurther, style: moreStyle),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: textStyle),
          maxLines: 4,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);

        final overflows = painter.didExceedMaxLines;
        final lines = painter.computeLineMetrics();
        final isFourLines = lines.length >= 4;

        if (!overflows && !isFourLines) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpenSheet,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: textStyle),
                const SizedBox(height: 6),
                Text(strings.readFurther, style: moreStyle),
              ],
            ),
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onOpenSheet,
          child: Stack(
            children: [
              Text(
                text,
                maxLines: 4,
                overflow: TextOverflow.clip,
                style: textStyle,
              ),
              Positioned(
                right: 0,
                bottom: 0,
                height: lineHeight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 64,
                      height: lineHeight,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            VixoColors.background.withValues(alpha: 0.0),
                            VixoColors.background,
                          ],
                        ),
                      ),
                    ),
                    ColoredBox(
                      color: VixoColors.background,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(strings.readFurther, style: moreStyle),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HorizontalDragBehavior extends MaterialScrollBehavior {
  const _HorizontalDragBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}
