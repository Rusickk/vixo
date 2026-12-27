import 'package:flutter/widgets.dart';

import '../theme/vixo_typography.dart';

/// Minimalist typographic Vixo wordmark (Onest ExtraBold, pure white).
class VixoLogo extends StatelessWidget {
  const VixoLogo({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Text(
      compact ? 'V' : 'Vixo',
      maxLines: 1,
      softWrap: false,
      style: VixoTypography.logo.copyWith(
        fontSize: compact ? 22 : 21,
      ),
    );
  }
}
