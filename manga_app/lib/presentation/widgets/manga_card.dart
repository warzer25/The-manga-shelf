import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_palette.dart';
import '../../domain/entities/manga.dart';

class MangaCard extends StatelessWidget {
  const MangaCard({super.key, required this.manga});

  final Manga manga;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push(
        '/source/${manga.key.sourceId}/manga/${manga.key.mangaId}',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: manga.coverUrl,
                fit: BoxFit.cover,
                width: double.infinity,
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
            ),
          ),
          const SizedBox(height: 8),
          Text(
            manga.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 3),
          MangaCardMeta(manga: manga),
        ],
      ),
    );
  }
}

/// Reusable row: `160 ch · ● Ongoing`. Shown on grid + carousel cards.
/// Renders nothing if both fields are null.
class MangaCardMeta extends StatelessWidget {
  const MangaCardMeta({super.key, required this.manga, this.light = false});

  final Manga manga;

  /// When true, uses white text (for dark overlays on trending cards).
  final bool light;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final hasChapter = manga.lastChapter != null;
    final hasStatus = manga.status != null;
    if (!hasChapter && !hasStatus) return const SizedBox.shrink();

    final textColor = light ? Colors.white70 : palette.textSecondary;
    final separatorColor = light ? Colors.white54 : palette.textTertiary;
    final shadow = light
        ? const [Shadow(color: Colors.black54, blurRadius: 2)]
        : null;
    const fontSize = 11.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasChapter)
          Flexible(
            child: Text(
              '${manga.lastChapter} ch',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
                color: textColor,
                shadows: shadow,
              ),
            ),
          ),
        if (hasChapter && hasStatus)
          Text(
            '  ·  ',
            style: TextStyle(fontSize: fontSize, color: separatorColor),
          ),
        if (hasStatus) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: _statusColor(context, manga.status!),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            _capitalize(manga.status!),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w500,
              color: textColor,
              shadows: shadow,
            ),
          ),
        ],
      ],
    );
  }

  static Color _statusColor(BuildContext context, String status) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    switch (status.toLowerCase()) {
      case 'ongoing':
        return palette.success;
      case 'completed':
        return Theme.of(context).colorScheme.primary;
      case 'hiatus':
        return palette.warning;
      case 'cancelled':
        return palette.danger;
      default:
        return palette.textTertiary;
    }
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}