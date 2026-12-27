import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/vixo_spacing.dart';

/// Horizontal scrollable row of poster cards with symmetrical spacing
/// and smooth mouse + touch drag support.
class VixoPosterRow extends StatelessWidget {
  const VixoPosterRow({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.cardWidth = 148,
    this.horizontalPadding = 0,
    this.gap = VixoSpacing.sm,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double cardWidth;
  final double horizontalPadding;
  final double gap;

  @override
  Widget build(BuildContext context) {
    // Poster height (2:3) + 8px gap + single-line title (~20px) + small buffer
    final rowHeight = (cardWidth * 1.5) + 32;

    return SizedBox(
      height: rowHeight,
      child: ScrollConfiguration(
        behavior: const _RowDragBehavior(),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          itemCount: itemCount,
          separatorBuilder: (_, _) => SizedBox(width: gap),
          itemBuilder: itemBuilder,
        ),
      ),
    );
  }
}

class _RowDragBehavior extends MaterialScrollBehavior {
  const _RowDragBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}
