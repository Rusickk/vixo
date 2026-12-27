import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/vixo_colors.dart';

/// Paired Mage Icons definition: outline for inactive, fill for active.
class VixoIconPair {
  const VixoIconPair({
    required this.linear,
    required this.bold,
  });

  final String linear;
  final String bold;

  String resolve({required bool active}) => active ? bold : linear;
}

/// Centralized local Mage Icons (Apache 2.0) SVG registry.
abstract final class VixoIcons {
  static const String _base = 'assets/icons/mage';

  // Primary navigation (outline + fill pairs)
  static const VixoIconPair home = VixoIconPair(
    linear: '$_base/home.svg',
    bold: '$_base/home-fill.svg',
  );
  static const VixoIconPair catalog = VixoIconPair(
    linear: '$_base/search.svg',
    bold: '$_base/search-fill.svg',
  );
  static const VixoIconPair library = VixoIconPair(
    linear: '$_base/bookmark.svg',
    bold: '$_base/bookmark-fill.svg',
  );
  static const VixoIconPair more = VixoIconPair(
    linear: '$_base/dots-horizontal.svg',
    bold: '$_base/dots-horizontal.svg',
  );
  static const VixoIconPair profile = VixoIconPair(
    linear: '$_base/user-circle.svg',
    bold: '$_base/user-circle-fill.svg',
  );

  // Shell & UI utility icons
  static const VixoIconPair sidebar = VixoIconPair(
    linear: '$_base/layout-left.svg',
    bold: '$_base/layout-left-fill.svg',
  );
  static const VixoIconPair settings = VixoIconPair(
    linear: '$_base/settings.svg',
    bold: '$_base/settings-fill.svg',
  );
  static const VixoIconPair notifications = VixoIconPair(
    linear: '$_base/bell-notification-square.svg',
    bold: '$_base/bell-notification-square-fill.svg',
  );

  // Action icons
  static const String play = '$_base/play-fill.svg';
  static const String pause = '$_base/pause-fill.svg';
  static const String rewind = '$_base/refresh-reverse.svg';
  static const String forward = '$_base/refresh.svg';
  static const String add = '$_base/plus.svg';
  static const String check = '$_base/check.svg';
  static const String trailer = '$_base/video-player.svg';
  static const String download = '$_base/download.svg';
  static const String heart = '$_base/heart.svg';
  static const String heartFill = '$_base/heart-fill.svg';
  static const String arrowLeft = '$_base/arrow-left.svg';
  static const String chevronLeft = '$_base/chevron-left.svg';
  static const String lock = '$_base/lock.svg';
  static const String unlocked = '$_base/unlocked.svg';
  static const String music = '$_base/music.svg';
  static const String subtitles = '$_base/note-text.svg';
  static const String screencast = '$_base/screencast.svg';
  static const String scaleUp = '$_base/scale-up.svg';
  static const String scaleDown = '$_base/scale-down.svg';
}

/// Renders a local Mage SVG icon with crisp monochrome tinting.
class VixoIcon extends StatelessWidget {
  const VixoIcon(
    this.assetPath, {
    super.key,
    this.size = 21,
    this.color = VixoColors.textPrimary,
  });

  final String assetPath;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
