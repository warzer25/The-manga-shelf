import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/data_providers.dart';
import '../widgets/continue_reading_card.dart';
import '../widgets/manga_carousel.dart';
import '../widgets/section_header.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(continueReadingProvider);
    final trending = ref.watch(trendingProvider);
    final newChapters = ref.watch(newChaptersProvider);
    final topRated = ref.watch(topRatedProvider);
    final recentlyAdded = ref.watch(recentlyAddedProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(trendingProvider);
            ref.invalidate(newChaptersProvider);
            ref.invalidate(topRatedProvider);
            ref.invalidate(recentlyAddedProvider);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const SliverToBoxAdapter(child: _HomeHeader()),

              // ── Continue reading ───────────────────────────────
              progress.when(
                loading: () => const SliverToBoxAdapter(
                  child: SizedBox.shrink(),
                ),
                error: (_, _) => const SliverToBoxAdapter(
                  child: SizedBox.shrink(),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: SizedBox.shrink(),
                    );
                  }
                  return SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(
                          title: 'Continue reading',
                          emoji: '📖',
                        ),
                        SizedBox(
                          height: 220,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: items.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, i) =>
                                ContinueReadingCard(progress: items[i]),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              // ── Trending ────────────────────────────────────────
              SliverToBoxAdapter(
                child: MangaCarousel(
                  title: 'Trending',
                  emoji: '🔥',
                  results: trending,
                  onSeeAll: () => context.go(
                    '/search?sort=trending&title=Trending',
                  ),
                ),
              ),

              // ── New chapters ────────────────────────────────────
              SliverToBoxAdapter(
                child: MangaCarousel(
                  title: 'New chapters',
                  emoji: '🆕',
                  results: newChapters,
                  onSeeAll: () => context.go(
                    '/search?sort=new&title=New+chapters',
                  ),
                ),
              ),

              // ── Top rated ───────────────────────────────────────
              SliverToBoxAdapter(
                child: MangaCarousel(
                  title: 'Top rated',
                  emoji: '⭐',
                  results: topRated,
                  onSeeAll: () => context.go(
                    '/search?sort=top&title=Top+rated',
                  ),
                ),
              ),

              // ── Recently added ──────────────────────────────────
              SliverToBoxAdapter(
                child: MangaCarousel(
                  title: 'Recently added',
                  emoji: '🕐',
                  results: recentlyAdded,
                  onSeeAll: () => context.go(
                    '/search?sort=recent&title=Recently+added',
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Discover',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Find your next read',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
    );
  }
}