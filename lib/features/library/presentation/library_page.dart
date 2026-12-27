import 'package:flutter/widgets.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/widgets/empty_section_view.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return EmptySectionView(title: AppStrings.of(context).navLibrary);
  }
}
