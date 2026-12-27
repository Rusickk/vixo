import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import '../core/platform/window_config.dart';
import '../core/settings/vixo_settings.dart';
import '../core/theme/vixo_theme.dart';
import 'router/app_router.dart';

class VixoApp extends StatefulWidget {
  const VixoApp({super.key});

  @override
  State<VixoApp> createState() => _VixoAppState();
}

class _VixoAppState extends State<VixoApp> {
  late GoRouter _router = createAppRouter();

  @override
  void reassemble() {
    super.reassemble();
    // Recreate GoRouter on hot reload (`r`) so newly added routes work immediately.
    final oldRouter = _router;
    _router = createAppRouter();
    oldRouter.dispose();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: VixoSettings.instance,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Vixo',
          debugShowCheckedModeBanner: false,
          theme: VixoTheme.dark,
          darkTheme: VixoTheme.dark,
          themeMode: ThemeMode.dark,
          locale: Locale(VixoSettings.instance.lang),
          supportedLocales: const [
            Locale('ru'),
            Locale('en'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _router,
          builder: (context, child) {
            final content = child ?? const SizedBox.shrink();
            return WindowConfig.isWindowsDesktop
                ? ExcludeSemantics(child: content)
                : content;
          },
        );
      },
    );
  }
}
