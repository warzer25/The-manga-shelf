import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_palette.dart';
import '../../domain/entities/manga.dart';
import 'section_header.dart';
import 'trending_card.dart';

/// One discover carousel — header + horizontal list of trending cards.
/// Handles loading skeletons and error states per-section so one failure
/// doesn't blank the whole Home screen.
class MangaCarousel extends StatelessWidget {
  const MangaCarousel({
    super.key,
    required this.title,
    required this.emoji,
    required this.results,
    required this.onSeeAll,
  });

  final String title;
  final String emoji;
  final AsyncValue<List<Manga>> results;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: title,
          emoji: emoji,
          action: 'See all',
          onActionTap: onSeeAll,
        ),
        SizedBox(
          height: 240,
          child: results.when(
            loading: () => const _SkeletonRow(),
            error: (err, _) => _ErrorRow(message: '$err'),
            data: (mangas) {
              if (mangas.isEmpty) {
                return Center(
                  child: Text(
                    'Nothing here yet',
                    style: TextStyle(
                      color: Theme.of(context)
                          .extension<AppPalette>()!
                          .textSecondary,
                    ),
                  ),
                );
              }
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: mangas.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) => TrendingCard(
                  manga: mangas[i],
                  rank: i + 1,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (context, _) => Container(
        width: 160,
        decoration: BoxDecoration(
          color: palette.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.border, width: 0.5),
        ),
      ),
    );
  }
}

class _ErrorRow extends StatelessWidget {
  const _ErrorRow({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: palette.textTertiary, size: 32),
            const SizedBox(height: 8),
            Text(
              'Could not load',
              style: TextStyle(color: palette.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}