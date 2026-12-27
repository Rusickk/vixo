import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../../../core/platform/window_config.dart';

/// Seamless transparent Windows title bar using native Windows 11 caption buttons
/// directly on top of Vixo's pure black AMOLED surface.
class WindowsTitleBar extends StatelessWidget {
  const WindowsTitleBar({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: WindowConfig.titleBarHeight,
      child: WindowCaption(
        backgroundColor: Colors.transparent,
        brightness: Brightness.dark,
      ),
    );
  }
}
