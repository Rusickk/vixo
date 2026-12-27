import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/api/vixo_api_client.dart';
import '../../../core/icons/vixo_icons.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/title_details_models.dart';
import '../../../core/platform/window_config.dart';
import '../../../core/settings/vixo_settings.dart';
import '../../../core/theme/vixo_colors.dart';
import '../../../core/theme/vixo_spacing.dart';
import '../../../core/theme/vixo_typography.dart';
import '../../../core/widgets/vixo_back_button.dart';
import '../../../core/widgets/vixo_buttons.dart';
import '../../../core/widgets/vixo_shimmer.dart';
import 'widgets/title_hero.dart';
import 'widgets/title_meta_sections.dart';
import 'widgets/trailers_sheet.dart';

/// Full-screen AMOLED Title Details screen (Movie / TV).
class TitlePage extends StatefulWidget {
  const TitlePage({
    super.key,
    required this.mediaType,
    required this.tmdbId,
  });

  final String mediaType;
  final int tmdbId;

  @override
  State<TitlePage> createState() => _TitlePageState();
}

class _TitlePageState extends State<TitlePage> {
  TitleDetailsData? _data;
  bool _loading = true;
  String? _error;
  bool _inLibrary = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TitlePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mediaType != widget.mediaType ||
        oldWidget.tmdbId != widget.tmdbId) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await VixoApiClient.instance.fetchTitleDetails(
        type: widget.mediaType,
        id: widget.tmdbId,
        lang: VixoSettings.instance.lang,
      );
      if (!mounted) return;
      setState(() {
        _data = result;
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

  void _openRelated(String type, int id) {
    context.push(AppRoutes.titlePath(type, id));
  }

  void _openTrailers() {
    final data = _data;
    if (data == null) return;
    showTrailersSheet(
      context,
      mediaType: data.type,
      tmdbId: data.ids.tmdb,
      mediaTitle: data.title,
      imdbId: data.ids.imdb,
      year: data.year,
      fallbackTrailers: data.trailers,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop =
        MediaQuery.sizeOf(context).width >= VixoSpacing.desktopBreakpoint;

    return ColoredBox(
      color: Colors.transparent,
      child: _loading
          ? _TitleLoadingView(isDesktop: isDesktop)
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
                          AppStrings.of(context).failedToLoadTitle,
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
          : Stack(
              fit: StackFit.expand,
              children: [
                SingleChildScrollView(
                  padding: EdgeInsets.only(
                    bottom: isDesktop ? VixoSpacing.xxl : 108,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isDesktop)
                        Stack(
                          children: [
                            TitleHero(
                              data: _data!,
                              isDesktop: true,
                              inLibrary: _inLibrary,
                              onWatch: () {},
                              onTrailer: _openTrailers,
                              onToggleLibrary: () =>
                                  setState(() => _inLibrary = !_inLibrary),
                              onDownload: () {},
                            ),
                            Positioned(
                              top: WindowConfig.topInset + 14,
                              left: 36,
                              child: const SafeArea(
                                bottom: false,
                                child: VixoBackButton(),
                              ),
                            ),
                          ],
                        )
                      else if (VixoSettings.instance.largeMobileBackdrop)
                        Stack(
                          children: [
                            TitleHero(
                              data: _data!,
                              isDesktop: false,
                              inLibrary: _inLibrary,
                              onWatch: () {},
                              onTrailer: _openTrailers,
                              onToggleLibrary: () =>
                                  setState(() => _inLibrary = !_inLibrary),
                              onDownload: () {},
                            ),
                            Positioned(
                              top: WindowConfig.topInset + 10,
                              left: 16,
                              child: const SafeArea(
                                bottom: false,
                                child: VixoBackButton(),
                              ),
                            ),
                          ],
                        )
                      else ...[
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              WindowConfig.topInset + 10,
                              16,
                              10,
                            ),
                            child: const Align(
                              alignment: Alignment.centerLeft,
                              child: VixoBackButton(),
                            ),
                          ),
                        ),
                        TitleHero(
                          data: _data!,
                          isDesktop: false,
                          inLibrary: _inLibrary,
                          onWatch: () {},
                          onTrailer: _openTrailers,
                          onToggleLibrary: () =>
                              setState(() => _inLibrary = !_inLibrary),
                          onDownload: () {},
                        ),
                      ],
                      const SizedBox(height: VixoSpacing.lg),
                      TitleMetaSections(
                        data: _data!,
                        isDesktop: isDesktop,
                        onOpenTitle: _openRelated,
                        onOpenPerson: (id) =>
                            context.push(AppRoutes.personPath(id)),
                      ),
                    ],
                  ),
                ),

                // Mobile docked bottom "Смотреть" CTA right above the bottom nav bar
                if (!isDesktop)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: ColoredBox(
                      color: VixoColors.background,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                        child: SizedBox(
                          width: double.infinity,
                          child: VixoPrimaryButton(
                            label: AppStrings.of(context).watch,
                            iconAsset: VixoIcons.play,
                            height: 46,
                            onTap: () {},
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

class _TitleLoadingView extends StatelessWidget {
  const _TitleLoadingView({required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final horizontalPad = isDesktop ? 36.0 : 16.0;

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isDesktop)
            SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  WindowConfig.topInset + 10,
                  16,
                  10,
                ),
                child: const Align(
                  alignment: Alignment.centerLeft,
                  child: VixoBackButton(),
                ),
              ),
            ),
          TitleHeroSkeleton(isDesktop: isDesktop),
          const SizedBox(height: VixoSpacing.lg),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPad),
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
                  width: 320,
                  height: 14,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: VixoSpacing.lg),
                VixoShimmerBox(
                  width: double.infinity,
                  height: 120,
                  borderRadius: BorderRadius.circular(VixoSpacing.radiusMedia),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
