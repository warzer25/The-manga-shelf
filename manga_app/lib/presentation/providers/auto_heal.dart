import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connectivity_provider.dart';
import 'data_providers.dart';

/// Side-effect-only widget that listens to connectivity transitions and
/// invalidates every network-backed provider on offline → online.
///
/// Mounted once at the tab shell, so it runs for the app's whole lifetime.
/// Screens don't need to know about this — they just watch their provider
/// as usual, and when the heal fires, the provider refetches and the
/// screen rebuilds naturally.
///
/// **Which providers get invalidated:**
///   - `trendingProvider`, `newChaptersProvider`, `topRatedProvider`,
///     `recentlyAddedProvider` — the 4 Home discover carousels
///   - `searchResultsProvider` — whole family (all cached search queries)
///   - `mangaDetailProvider` — whole family (all open Detail screens)
///   - `chapterPagesProvider` — whole family (any open Reader)
///
/// **Which providers are NOT invalidated:**
///   - `favoritesProvider`, `continueReadingProvider`, `downloadsProvider`
///     — Hive-backed, connectivity is irrelevant
///   - `settingsProvider`, `isFavoriteProvider` — local state
class AutoHeal extends ConsumerStatefulWidget {
  const AutoHeal({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutoHeal> createState() => _AutoHealState();
}

class _AutoHealState extends ConsumerState<AutoHeal> {
  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<ConnectionStatus>>(connectivityProvider,
        (previous, next) {
      final wasOffline = previous?.value == ConnectionStatus.offline;
      final isOnline = next.value == ConnectionStatus.online;

      if (wasOffline && isOnline) {
        ref.invalidate(trendingProvider);
        ref.invalidate(newChaptersProvider);
        ref.invalidate(topRatedProvider);
        ref.invalidate(recentlyAddedProvider);
        ref.invalidate(searchPaginationProvider);
        ref.invalidate(mangaDetailProvider);
        ref.invalidate(chapterPagesProvider);
      }
    });

    return widget.child;
  }
}