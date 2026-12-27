import 'package:flutter/widgets.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/widgets/empty_section_view.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return EmptySectionView(title: AppStrings.of(context).navProfile);
  }
}
