import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_palette.dart';
import '../../domain/entities/reading_progress.dart';

/// Compact shelf card showing cover, progress bar, and current position.
class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({super.key, required this.progress});

  final ReadingProgress progress;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final primary = Theme.of(context).colorScheme.primary;
    final fraction = progress.pageCount == 0
        ? 0.0
        : (progress.pageIndex + 1) / progress.pageCount;

    return SizedBox(
      width: 140,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push(
          '/source/${progress.mangaKey.sourceId}/manga/${progress.mangaKey.mangaId}'
          '/chapter/${progress.chapterId}',
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: progress.coverUrl,
                      fit: BoxFit.cover,
                      fadeInDuration: const Duration(milliseconds: 200),
                      placeholder: (context, url) =>
                          Container(color: palette.surfaceElevated),
                      errorWidget: (context, url, error) => Container(
                        color: palette.surfaceElevated,
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          color: palette.textTertiary,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 4,
                        color: Colors.black.withValues(alpha: 0.4),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: fraction.clamp(0.0, 1.0),
                          child: Container(color: primary),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              progress.mangaTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Ch. ${progress.chapterNumber} · p.${progress.pageIndex + 1}/${progress.pageCount}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}