import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';

import 'app/vixo_app.dart';
import 'core/platform/window_config.dart';
import 'core/settings/vixo_settings.dart';
import 'core/theme/vixo_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: VixoColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  await VixoSettings.instance.init();
  await WindowConfig.init(initialMica: VixoSettings.instance.useWindowsMica);

  runApp(const VixoApp());
}
