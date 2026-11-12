import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../screens/detail_screen.dart';
import '../screens/downloads_screen.dart';
import '../screens/home_screen.dart';
import '../screens/library_screen.dart';
import '../screens/reader_screen.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/connectivity_provider.dart';
import '../widgets/offline_banner.dart';
import '../providers/auto_heal.dart';
/// Root navigator key — owned by GoRouter.
/// Used by Detail and Reader so they push OUTSIDE the tab shell
/// (full screen, hiding the bottom bar). This is the `parentNavigatorKey`
/// escape hatch from the go_router docs.
final GlobalKey<NavigatorState> _rootNavigatorKey =
GlobalKey<NavigatorState>(debugLabel: 'root');

/// The app's complete route tree.
///
/// Structure:
///   StatefulShellRoute.indexedStack  ← bottom tab bar with per-tab state
///     ├─ Branch 0: /home
///     ├─ Branch 1: /search
///     ├─ Branch 2: /library
///     └─ Branch 3: /downloads
///
///   /source/:sourceId/manga/:mangaId                       ← full screen
///   /source/:sourceId/manga/:mangaId/chapter/:chapterId    ← full screen
///   /settings                                              ← full screen
GoRouter createRouter() {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    routes: [
      // ═══════════════════════════════════════════════════════════════
      // TAB SHELL — bottom navigation with per-tab state preservation
      // ═══════════════════════════════════════════════════════════════
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _TabScaffold(navigationShell: navigationShell);
        },
        branches: [
          // ── Branch 0: Home ─────────────────────────────────────────
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          // ── Branch 1: Search ───────────────────────────────────────
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                name: 'search',
                builder: (context, state) {
                  final params = state.uri.queryParameters;
                  return SearchScreen(
                    initialSort: params['sort'],
                    initialTitle: params['title']?.replaceAll('+', ' '),
                  );
                },
              ),
            ],
          ),
          // ── Branch 2: Library ──────────────────────────────────────
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                name: 'library',
                builder: (context, state) => const LibraryScreen(),
              ),
            ],
          ),
          // ── Branch 3: Downloads ────────────────────────────────────
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/downloads',
                name: 'downloads',
                builder: (context, state) => const DownloadsScreen(),
              ),
            ],
          ),
        ],
      ),

      // ═══════════════════════════════════════════════════════════════
      // FULL-SCREEN ROUTES — outside the tab shell
      // parentNavigatorKey: _rootNavigatorKey → covers the bottom bar
      // ═══════════════════════════════════════════════════════════════
      GoRoute(
        path: '/source/:sourceId/manga/:mangaId',
        name: 'detail',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          return DetailScreen(
            sourceId: state.pathParameters['sourceId']!,
            mangaId: state.pathParameters['mangaId']!,
          );
        },
      ),
      GoRoute(
        path: '/source/:sourceId/manga/:mangaId/chapter/:chapterId',
        name: 'reader',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          return ReaderScreen(
            sourceId: state.pathParameters['sourceId']!,
            mangaId: state.pathParameters['mangaId']!,
            chapterId: state.pathParameters['chapterId']!,
          );
        },
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}

/// The shell scaffold: bottom nav bar + the active branch's content.
///
/// `navigationShell` is an IndexedStack that holds all four branches.
/// Tapping a tab calls `goBranch(index)` — which switches the visible
/// branch WITHOUT destroying the others' state.
class _TabScaffold extends ConsumerWidget {
  const _TabScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline = ref.watch(isOfflineProvider);
    final showBanner = isOffline &&
        (navigationShell.currentIndex == 0 || navigationShell.currentIndex == 1);

    return AutoHeal(
      child: Scaffold(
        body: Column(
          children: [
            if (showBanner)
              const SafeArea(bottom: false, child: OfflineBanner()),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: showBanner,
                child: navigationShell,
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.search_outlined),
              selectedIcon: Icon(Icons.search),
              label: 'Search',
            ),
            NavigationDestination(
              icon: Icon(Icons.book_outlined),
              selectedIcon: Icon(Icons.book),
              label: 'Library',
            ),
            NavigationDestination(
              icon: Icon(Icons.download_outlined),
              selectedIcon: Icon(Icons.download),
              label: 'Downloads',
            ),
          ],
        ),
      ),
    );
  }
}