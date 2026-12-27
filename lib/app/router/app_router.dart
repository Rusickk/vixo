import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/catalog/presentation/catalog_page.dart';
import '../../features/dev/presentation/dev_page.dart';
import '../../features/downloads/presentation/downloads_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/library/presentation/library_page.dart';
import '../../features/person/presentation/person_page.dart';
import '../../features/player/presentation/player_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/shell/presentation/vixo_shell.dart';
import '../../features/title/presentation/title_page.dart';
import 'app_routes.dart';

/// Declarative application router factory (recreated on hot reload).
/// Root ShellRoute keeps Desktop Sidebar / Mobile Bottom Bar visible on EVERY screen.
GoRouter createAppRouter() => GoRouter(
  initialLocation: AppRoutes.home,
  routes: [
    GoRoute(
      path: '/',
      redirect: (_, _) => AppRoutes.home,
    ),
    // Fullscreen immersive player outside VixoShell.
    // opaque: true stops painting VixoShell underneath so PlayerPage's transparent
    // Material lets Windows D3D11 HdrVideo (gpu-next) show straight through!
    GoRoute(
      path: AppRoutes.player,
      pageBuilder: (context, state) {
        final url = state.uri.queryParameters['url'] ?? '';
        final youtubeKey = state.uri.queryParameters['yt'];
        final title = state.uri.queryParameters['title'];
        final subtitle = state.uri.queryParameters['subtitle'];
        return CustomTransitionPage<void>(
          key: state.pageKey,
          opaque: true,
          barrierColor: const Color(0x00000000),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          transitionsBuilder: (_, _, _, child) => child,
          child: PlayerPage(
            url: url,
            youtubeKey: youtubeKey,
            title: title,
            subtitle: subtitle,
          ),
        );
      },
    ),
    ShellRoute(
      builder: (context, state, child) {
        return VixoShell(
          location: state.uri.path,
          child: child,
        );
      },
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => navigationShell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  pageBuilder: (context, state) => const NoTransitionPage(
                    child: HomePage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.catalog,
                  pageBuilder: (context, state) => const NoTransitionPage(
                    child: CatalogPage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.library,
                  pageBuilder: (context, state) => const NoTransitionPage(
                    child: LibraryPage(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  pageBuilder: (context, state) => const NoTransitionPage(
                    child: ProfilePage(),
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.title,
          pageBuilder: (context, state) {
            final type = state.pathParameters['type'] == 'tv' ? 'tv' : 'movie';
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            return NoTransitionPage(
              child: TitlePage(mediaType: type, tmdbId: id),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.person,
          pageBuilder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            return NoTransitionPage(
              child: PersonPage(personId: id),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.settings,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: SettingsPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.downloads,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: DownloadsPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.dev,
          pageBuilder: (context, state) => const NoTransitionPage(
            child: DevPage(),
          ),
        ),
      ],
    ),
  ],
);
