import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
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
///   - `homeFeedProvider` — the visible Home feed
///   - `searchResultsProvider` — whole family (all cached queries)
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
      final wasOffline =
          previous?.value == ConnectionStatus.offline;
      final isOnline = next.value == ConnectionStatus.online;

      if (wasOffline && isOnline) {
        // Ignore unused-return values; invalidate returns void.
        ref.invalidate(homeFeedProvider);
        ref.invalidate(searchResultsProvider);
        ref.invalidate(mangaDetailProvider);
        ref.invalidate(chapterPagesProvider);
      }
    });

    return widget.child;
  }
}