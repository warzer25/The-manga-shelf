import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/manga.dart';
import 'package:cached_network_image/cached_network_image.dart';
/// Reusable manga card — used by Home and (later) Search and Library.
///
/// Tapping pushes the Detail route. Because Detail is registered with
/// `parentNavigatorKey: _rootNavigatorKey` in app_router.dart, pushing it
/// from inside the tab shell covers the bottom bar (full-screen).
class MangaCard extends StatelessWidget {
  const MangaCard({super.key, required this.manga});

  final Manga manga;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => context.push(
        '/source/${manga.key.sourceId}/manga/${manga.key.mangaId}',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(
                imageUrl: manga.coverUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                placeholder: (context, url) => Container(
                  color: Colors.grey.shade200,
                  child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey.shade300,
                  child: const Icon(Icons.image_not_supported_outlined),
                ),
              ),
            ),

          ),
          const SizedBox(height: 6),
          Text(
            manga.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (manga.author != null)
            Text(
              manga.author!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
        ],
      ),
    );
  }
}