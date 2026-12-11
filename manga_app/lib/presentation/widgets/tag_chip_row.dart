import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/nsfw_tags.dart';
import '../../core/theme/app_palette.dart';
import '../providers/data_providers.dart';
import 'tag_filter_sheet.dart';

const int kMaxSelectedTags = 5;

class TagChipRow extends ConsumerWidget {
  const TagChipRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagsAsync = ref.watch(tagsProvider);
    final selected = ref.watch(selectedFilterTagsProvider);
    final notifier = ref.read(selectedFilterTagsProvider.notifier);
    final nsfw = ref.watch(nsfwChipProvider);
    final nsfwNotifier = ref.read(nsfwChipProvider.notifier);
    final palette = Theme.of(context).extension<AppPalette>()!;

    return SizedBox(
      height: 44,
      child: tagsAsync.when(
        loading: () => ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: List.generate(4, (i) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Container(
                width: 80,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.surfaceElevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.border, width: 0.5),
                ),
              ),
            );
          }),
        ),
        error: (_, _) => const SizedBox.shrink(),
        data: (allTags) {
          // Hide NSFW tag names entirely unless the Settings toggle is on.
          final visibleTags = nsfw
              ? allTags
              : allTags.where((t) => !isNsfwTag(t)).toList();

          final genres = visibleTags
              .where((t) => t.group == 'genre')
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));

          return ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              // NSFW chip only appears when NSFW is enabled in Settings.
              // It's a status indicator + quick "turn off" — not a way to
              // enable NSFW (that lives only in Settings).
              if (nsfw) ...[
                _NsfwChip(
                  selected: nsfw,
                  onTap: nsfwNotifier.toggle,
                ),
                const SizedBox(width: 8),
              ],
              _Chip(
                label: 'All',
                selected: selected.isEmpty,
                onTap: notifier.clear,
              ),
              for (final tag in genres) ...[
                const SizedBox(width: 8),
                _Chip(
                  label: tag.name,
                  selected: selected.contains(tag.id),
                  onTap: () => _toggleTag(context, ref, selected, tag.id),
                ),
              ],
              const SizedBox(width: 8),
              _MoreFiltersChip(
                count: selected.length,
                onTap: () => _openSheet(context),
              ),
            ],
          );
        },
      ),
    );
  }

  void _toggleTag(
      BuildContext context,
      WidgetRef ref,
      Set<String> current,
      String tagId,
      ) {
    final notifier = ref.read(selectedFilterTagsProvider.notifier);
    final next = Set<String>.from(current);
    if (next.contains(tagId)) {
      next.remove(tagId);
    } else {
      if (next.length >= kMaxSelectedTags) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Maximum $kMaxSelectedTags filters selected'),
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }
      next.add(tagId);
    }
    notifier.set(next);
  }

  void _openSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const TagFilterSheet(),
    );
  }
}

/// Red-accent chip that appears only when NSFW is enabled.
/// Filled red when selected; taps toggle NSFW off.
class _NsfwChip extends StatelessWidget {
  const _NsfwChip({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final red = Colors.red.shade600;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? red : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: red,
            width: selected ? 0 : 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.explicit_outlined,
              size: 14,
              color: selected ? Colors.white : red,
            ),
            const SizedBox(width: 4),
            Text(
              '18+',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : red,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    final primary = Theme.of(context).colorScheme.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? primary : palette.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? primary : palette.border,
            width: selected ? 0 : 0.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MoreFiltersChip extends StatelessWidget {
  const _MoreFiltersChip({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: count > 0
              ? primary.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: primary, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune, size: 14, color: primary),
            const SizedBox(width: 4),
            Text(
              count > 0 ? 'Filters ($count)' : 'More filters',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}