import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/models/title_details_models.dart';
import '../../../../core/theme/vixo_colors.dart';
import '../../../../core/theme/vixo_spacing.dart';
import '../../../../core/theme/vixo_typography.dart';
import '../../../../core/widgets/vixo_bottom_sheet.dart';

/// Android Material 3 style bottom sheet showing full title overview + stacked metadata.
Future<void> showTitleDetailsSheet(
  BuildContext context, {
  required TitleDetailsData data,
}) {
  return showVixoBottomSheet<void>(
    context: context,
    title: data.title,
    scrollable: true,
    maxHeightFactor: 0.90,
    builder: (sheetContext, scrollController) {
      final strings = AppStrings.of(sheetContext);
      final rows = _buildSheetRows(data, strings);

      return SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.tagline != null && data.tagline!.trim().isNotEmpty) ...[
              Text(
                data.tagline!.trim(),
                style: VixoTypography.bodySmall.copyWith(
                  color: VixoColors.textSecondary,
                ),
              ),
              const SizedBox(height: VixoSpacing.xs),
            ],
            if (data.overview != null && data.overview!.trim().isNotEmpty)
              Text(
                data.overview!.trim(),
                style: VixoTypography.body.copyWith(
                  fontSize: 15,
                  color: Colors.white.withValues(alpha: 0.92),
                  height: 1.55,
                ),
              ),
            if ((data.overview != null && data.overview!.trim().isNotEmpty) &&
                rows.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Divider(
                height: 1,
                thickness: 1,
                color: VixoColors.border,
              ),
              const SizedBox(height: 20),
            ],
            for (var i = 0; i < rows.length; i++) ...[
              Text(
                rows[i].$1,
                style: VixoTypography.bodySmall.copyWith(
                  fontSize: 13,
                  color: VixoColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                rows[i].$2,
                style: VixoTypography.body.copyWith(
                  fontSize: 15,
                  color: VixoColors.textPrimary,
                  height: 1.4,
                ),
              ),
              if (i < rows.length - 1) const SizedBox(height: 16),
            ],
          ],
        ),
      );
    },
  );
}

List<(String, String)> _buildSheetRows(
  TitleDetailsData d,
  AppStrings strings,
) {
  final rows = <(String, String)>[];

  if (d.originalTitle != null && d.originalTitle!.trim().isNotEmpty) {
    rows.add((strings.originalName, d.originalTitle!.trim()));
  }

  if (d.year != null) {
    final yearText =
        (d.type == 'tv' && d.endYear != null && d.endYear != d.year)
            ? '${d.year}–${d.endYear}'
            : '${d.year}';
    rows.add((strings.yearLabel, yearText));
  }

  if (d.runtime != null && d.runtime! > 0) {
    rows.add((
      strings.durationLabel,
      strings.formatRuntime(d.runtime!, isTv: d.type == 'tv'),
    ));
  }

  if (d.type == 'tv' &&
      (d.seasonsCount ?? 0) > 0 &&
      (d.episodesCount ?? 0) > 0) {
    rows.add(
      (strings.seasonsAndEpisodes, '${d.seasonsCount} / ${d.episodesCount}'),
    );
  }

  if (d.countries.isNotEmpty) {
    rows.add((
      strings.countriesLabel,
      d.countries.map((c) => c.name).join(', '),
    ));
  }

  if (d.genres.isNotEmpty) {
    rows.add((
      strings.genresLabel,
      d.genres.map((g) => _capitalize(g.name)).join(', '),
    ));
  }

  if (d.directors.isNotEmpty) {
    rows.add((
      strings.director,
      d.directors.take(4).map((p) => p.name).join(', '),
    ));
  }

  if (d.writers.isNotEmpty) {
    rows.add((
      strings.writers,
      d.writers.take(4).map((p) => p.name).join(', '),
    ));
  }

  if (d.companies.isNotEmpty) {
    rows.add((
      strings.production,
      d.companies.take(5).map((c) => c.name).join(', '),
    ));
  }

  if (d.budget != null && d.budget! > 0) {
    rows.add((strings.budget, '\$${_formatNumber(d.budget!)}'));
  }

  if (d.revenue != null && d.revenue! > 0) {
    rows.add((strings.revenue, '\$${_formatNumber(d.revenue!)}'));
  }

  if (d.status != null && d.status!.isNotEmpty) {
    rows.add((strings.status, strings.localizeStatus(d.status!)));
  }

  return rows;
}

String _capitalize(String value) {
  if (value.isEmpty) return value;
  return value[0].toUpperCase() + value.substring(1);
}

String _formatNumber(int n) {
  final str = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final remaining = str.length - i;
    if (i > 0 && remaining % 3 == 0) buf.write(' ');
    buf.write(str[i]);
  }
  return buf.toString();
}
