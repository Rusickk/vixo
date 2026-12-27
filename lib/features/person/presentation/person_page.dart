import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/api/vixo_api_client.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/person_details_models.dart';
import '../../../core/platform/window_config.dart';
import '../../../core/settings/vixo_settings.dart';
import '../../../core/theme/vixo_colors.dart';
import '../../../core/theme/vixo_spacing.dart';
import '../../../core/theme/vixo_typography.dart';
import '../../../core/widgets/vixo_back_button.dart';
import '../../../core/widgets/vixo_buttons.dart';
import '../../../core/widgets/vixo_network_image.dart';
import '../../../core/widgets/vixo_poster_card.dart';
import '../../../core/widgets/vixo_poster_row.dart';
import '../../../core/widgets/vixo_shimmer.dart';

/// Person / Actor details page (1 API call):
/// - Mobile: full-bleed top portrait with smooth fade to #000000 + name (no "Актёр" pill),
///   clean info rows (Дата рождения + age, Место рождения, Все проекты), Biography.
/// - Desktop: left framed portrait + right name, info rows, and biography.
/// - Below: "Фильмы" row, "Сериалы" row, and tabbed full "Фильмография" as a clean
///   text list with 1px hairline dividers.
class PersonPage extends StatefulWidget {
  const PersonPage({
    super.key,
    required this.personId,
  });

  final int personId;

  @override
  State<PersonPage> createState() => _PersonPageState();
}

class _PersonPageState extends State<PersonPage> {
  PersonDetailsData? _data;
  bool _loading = true;
  String? _error;
  int _selectedFilmographyTab = 0;
  bool _bioExpanded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PersonPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.personId != widget.personId) {
      _selectedFilmographyTab = 0;
      _bioExpanded = false;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await VixoApiClient.instance.fetchPersonDetails(
        id: widget.personId,
        lang: VixoSettings.instance.lang,
      );
      if (!mounted) return;
      setState(() {
        _data = result;
        _selectedFilmographyTab = 0;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;

    return ColoredBox(
      color: Colors.transparent,
      child: _loading
          ? _PersonLoadingSkeleton(isDesktop: isDesktop)
          : (_error != null || _data == null)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: isDesktop ? 36 : 16,
                      top: WindowConfig.topInset + 14,
                    ),
                    child: const VixoBackButton(),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppStrings.of(context).failedToLoadPerson,
                          style: VixoTypography.subheading,
                        ),
                        const SizedBox(height: VixoSpacing.sm),
                        VixoPrimaryButton(
                          label: AppStrings.of(context).retry,
                          onTap: _load,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          : _buildContent(_data!, isDesktop: isDesktop),
    );
  }

  Widget _buildContent(PersonDetailsData data, {required bool isDesktop}) {
    final strings = AppStrings.of(context);
    final horizontalPad = isDesktop ? 36.0 : 16.0;
    final cardWidth = isDesktop ? 152.0 : 124.0;
    final groups = data.filmographyGroups;
    final safeTab = groups.isEmpty
        ? 0
        : _selectedFilmographyTab.clamp(0, groups.length - 1);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: VixoSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isDesktop)
            _DesktopPersonHeader(
              data: data,
              horizontalPad: horizontalPad,
              bioExpanded: _bioExpanded,
              onToggleBio: () => setState(() => _bioExpanded = !_bioExpanded),
            )
          else
            _MobilePersonHeader(
              data: data,
              horizontalPad: horizontalPad,
              bioExpanded: _bioExpanded,
              onToggleBio: () => setState(() => _bioExpanded = !_bioExpanded),
            ),

          // Movies row
          if (data.movies.isNotEmpty) ...[
            const SizedBox(height: VixoSpacing.xl),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              child: Text(strings.movies, style: VixoTypography.subheading),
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
          ],

          // TV row
          if (data.tv.isNotEmpty) ...[
            const SizedBox(height: VixoSpacing.xl),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              child: Text(strings.tvShows, style: VixoTypography.subheading),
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

          // Full Filmography with role tabs + hairline text list
          if (groups.isNotEmpty) ...[
            const SizedBox(height: VixoSpacing.xl),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.filmography, style: VixoTypography.subheading),
                  const SizedBox(height: VixoSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < groups.length; i++) ...[
                          _RoleTabChip(
                            label:
                                '${strings.filmographyRoleLabel(groups[i].key)}  ${groups[i].items.length}',
                            selected: i == safeTab,
                            onTap: () =>
                                setState(() => _selectedFilmographyTab = i),
                          ),
                          if (i < groups.length - 1)
                            const SizedBox(width: VixoSpacing.xs),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: VixoSpacing.md),
                  _FilmographyTextList(
                    items: groups[safeTab].items,
                    onTapItem: (item) => context.push(
                      AppRoutes.titlePath(item.type, item.id),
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
}

class _MobilePersonHeader extends StatelessWidget {
  const _MobilePersonHeader({
    required this.data,
    required this.horizontalPad,
    required this.bioExpanded,
    required this.onToggleBio,
  });

  final PersonDetailsData data;
  final double horizontalPad;
  final bool bioExpanded;
  final VoidCallback onToggleBio;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final photoHeight = (constraints.maxWidth * 1.12).clamp(320.0, 520.0);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: double.infinity,
              height: photoHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (VixoSettings.instance.isMicaActive)
                    ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.52, 0.84, 1.0],
                        colors: [
                          Colors.white,
                          Colors.white,
                          Color(0x44FFFFFF),
                          Colors.transparent,
                        ],
                      ).createShader(bounds),
                      child: VixoNetworkImage(
                        image: data.photo,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        errorFallback: const VixoPersonFallback(iconSize: 72),
                      ),
                    )
                  else ...[
                    VixoNetworkImage(
                      image: data.photo,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorFallback: const VixoPersonFallback(iconSize: 72),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.48, 0.82, 1.0],
                          colors: [
                            Colors.black.withValues(alpha: 0.28),
                            Colors.transparent,
                            VixoColors.background.withValues(alpha: 0.82),
                            VixoColors.background,
                          ],
                        ),
                      ),
                    ),
                  ],
                  Positioned(
                    top: WindowConfig.topInset + 12,
                    left: horizontalPad,
                    child: const SafeArea(
                      bottom: false,
                      child: VixoBackButton(),
                    ),
                  ),
                  Positioned(
                    left: horizontalPad,
                    right: horizontalPad,
                    bottom: VixoSpacing.md,
                    child: Text(
                      data.name,
                      textAlign: TextAlign.center,
                      style: VixoTypography.display.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: VixoSpacing.sm),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPad),
              child: _PersonFactsAndBio(
                data: data,
                bioExpanded: bioExpanded,
                onToggleBio: onToggleBio,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DesktopPersonHeader extends StatelessWidget {
  const _DesktopPersonHeader({
    required this.data,
    required this.horizontalPad,
    required this.bioExpanded,
    required this.onToggleBio,
  });

  final PersonDetailsData data;
  final double horizontalPad;
  final bool bioExpanded;
  final VoidCallback onToggleBio;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(VixoSpacing.radiusMedia);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPad,
        WindowConfig.topInset + 14,
        horizontalPad,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const VixoBackButton(),
          const SizedBox(height: VixoSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 210,
                height: 280,
                child: ClipRRect(
                  borderRadius: radius,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      VixoNetworkImage(
                        image: data.photo,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                        errorFallback: const VixoPersonFallback(iconSize: 56),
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
              const SizedBox(width: VixoSpacing.xl),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.name,
                        style: VixoTypography.display.copyWith(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: VixoSpacing.md),
                      _PersonFactsAndBio(
                        data: data,
                        bioExpanded: bioExpanded,
                        onToggleBio: onToggleBio,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PersonFactsAndBio extends StatelessWidget {
  const _PersonFactsAndBio({
    required this.data,
    required this.bioExpanded,
    required this.onToggleBio,
  });

  final PersonDetailsData data;
  final bool bioExpanded;
  final VoidCallback onToggleBio;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final rows = <(String, String)>[];

    if (data.birthday != null) {
      rows.add((
        strings.birthday,
        _formatBirthdayWithAge(strings, data.birthday!, data.deathday),
      ));
    }
    if (data.deathday != null) {
      rows.add((strings.deathday, strings.formatDate(data.deathday!)));
    }
    if (data.placeOfBirth != null && data.placeOfBirth!.isNotEmpty) {
      rows.add((strings.placeOfBirth, data.placeOfBirth!));
    }
    if (data.totalProjects > 0) {
      rows.add((strings.totalProjects, '${data.totalProjects}'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rows[i].$1,
                  style: VixoTypography.bodySmall.copyWith(
                    color: VixoColors.textSecondary,
                  ),
                ),
                const SizedBox(width: VixoSpacing.md),
                Expanded(
                  child: Text(
                    rows[i].$2,
                    textAlign: TextAlign.right,
                    style: VixoTypography.bodySmall.copyWith(
                      color: VixoColors.textPrimary,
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
        if (data.biography != null && data.biography!.isNotEmpty) ...[
          const SizedBox(height: VixoSpacing.lg),
          Text(strings.biography, style: VixoTypography.subheading),
          const SizedBox(height: VixoSpacing.xs),
          Text(
            data.biography!,
            maxLines: bioExpanded ? null : 5,
            overflow: bioExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
            style: VixoTypography.body.copyWith(
              color: Colors.white.withValues(alpha: 0.86),
              height: 1.5,
            ),
          ),
          if (data.biography!.length > 260) ...[
            const SizedBox(height: 6),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onToggleBio,
                child: Text(
                  bioExpanded ? strings.collapse : strings.readMore,
                  style: VixoTypography.bodySmall.copyWith(
                    color: VixoColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  static String _formatBirthdayWithAge(
    AppStrings strings,
    String birthIso,
    String? deathIso,
  ) {
    final birth = DateTime.tryParse(birthIso);
    if (birth == null) return birthIso;
    final ref = deathIso != null
        ? (DateTime.tryParse(deathIso) ?? DateTime.now())
        : DateTime.now();
    var age = ref.year - birth.year;
    if (ref.month < birth.month ||
        (ref.month == birth.month && ref.day < birth.day)) {
      age--;
    }
    final formatted = strings.formatDate(birthIso);
    return age >= 0 ? '$formatted · $age' : formatted;
  }
}

class _RoleTabChip extends StatefulWidget {
  const _RoleTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_RoleTabChip> createState() => _RoleTabChipState();
}

class _RoleTabChipState extends State<_RoleTabChip> {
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

class _FilmographyTextList extends StatelessWidget {
  const _FilmographyTextList({
    required this.items,
    required this.onTapItem,
  });

  final List<FilmographyItem> items;
  final ValueChanged<FilmographyItem> onTapItem;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          _FilmographyRow(
            item: items[i],
            onTap: () => onTapItem(items[i]),
          ),
          if (i < items.length - 1)
            const Divider(height: 1, thickness: 1, color: VixoColors.border),
        ],
      ],
    );
  }
}

class _FilmographyRow extends StatefulWidget {
  const _FilmographyRow({
    required this.item,
    required this.onTap,
  });

  final FilmographyItem item;
  final VoidCallback onTap;

  @override
  State<_FilmographyRow> createState() => _FilmographyRowState();
}

class _FilmographyRowState extends State<_FilmographyRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          color: _hovered
              ? VixoColors.surfaceElevated.withValues(alpha: 0.52)
              : Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  item.year != null ? '${item.year}' : '—',
                  style: VixoTypography.bodySmall.copyWith(
                    color: VixoColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: VixoSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VixoTypography.body.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (item.role != null && item.role!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.role!,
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
              if (item.rating != null) ...[
                const SizedBox(width: VixoSpacing.md),
                Text(
                  item.rating!.toStringAsFixed(1),
                  style: VixoTypography.bodySmall.copyWith(
                    color: VixoColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonLoadingSkeleton extends StatelessWidget {
  const _PersonLoadingSkeleton({required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final horizontalPad = isDesktop ? 36.0 : 16.0;
    final radius = BorderRadius.circular(VixoSpacing.radiusMedia);

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            Padding(
              padding: EdgeInsets.fromLTRB(horizontalPad, 68, horizontalPad, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  VixoShimmerBox(
                    width: 210,
                    height: 280,
                    borderRadius: radius,
                  ),
                  const SizedBox(width: VixoSpacing.xl),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VixoShimmerBox(
                          width: 260,
                          height: 32,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        const SizedBox(height: VixoSpacing.lg),
                        for (var i = 0; i < 3; i++) ...[
                          VixoShimmerBox(
                            width: double.infinity,
                            height: 14,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            const VixoShimmerBox(width: double.infinity, height: 380),
          const SizedBox(height: VixoSpacing.xl),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
            child: Column(
              children: [
                for (var i = 0; i < 6; i++) ...[
                  VixoShimmerBox(
                    width: double.infinity,
                    height: 14,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
