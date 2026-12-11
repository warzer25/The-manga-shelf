import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_palette.dart';
import '../../domain/entities/tag.dart';
import '../providers/data_providers.dart';
import 'tag_chip_row.dart' show kMaxSelectedTags;
import '../../core/nsfw_tags.dart';


const _groupLabels = <String, String>{
  'genre': 'GENRE',
  'theme': 'THEME',
  'format': 'FORMAT',
  'demographic': 'DEMOGRAPHIC',
};

const _groupOrder = <String>['genre', 'theme', 'format', 'demographic'];

/// Full-screen filter picker. All tags grouped, multi-select with AND mode.
class TagFilterSheet extends ConsumerWidget {
  const TagFilterSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagsAsync = ref.watch(tagsProvider);
    final selected = ref.watch(selectedFilterTagsProvider);
    final nsfw = ref.watch(nsfwChipProvider);
    final palette = Theme.of(context).extension<AppPalette>()!;

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
              child: Row(
                children: [
                  Text(
                    'Filters',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  if (selected.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${selected.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (selected.isNotEmpty)
                    TextButton(
                      onPressed: () =>
                          ref
                              .read(selectedFilterTagsProvider.notifier)
                              .clear(),
                      child: const Text('Clear'),
                    ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Body
            Expanded(
              child: tagsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Could not load filters',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ),
                ),
                data: (allTags) {
                  final visibleTags = nsfw
                      ? allTags
                      : allTags.where((t) => !isNsfwTag(t)).toList();
                  final grouped = <String, List<Tag>>{};
                  for (final t in visibleTags) {
                    grouped.putIfAbsent(t.group, () => []).add(t);
                  }

                  for (final list in grouped.values) {
                    list.sort((a, b) => a.name.compareTo(b.name));
                  }

                  return ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    children: [
                      for (final group in _groupOrder)
                        if (grouped[group]?.isNotEmpty == true) ...[
                          Text(
                            _groupLabels[group] ?? group.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: palette.textTertiary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final tag in grouped[group]!)
                                _SheetChip(
                                  label: tag.name,
                                  selected: selected.contains(tag.id),
                                  onTap: () => _toggle(
                                    context,
                                    ref,
                                    selected,
                                    tag.id,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 24),
                        ],
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  void _toggle(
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
}

class _SheetChip extends StatelessWidget {
  const _SheetChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}