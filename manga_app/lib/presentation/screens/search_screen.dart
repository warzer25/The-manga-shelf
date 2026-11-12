import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/data_providers.dart';
import '../widgets/error_view.dart';
import '../widgets/manga_card.dart';
import '../widgets/tag_chip_row.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialSort, this.initialTitle});

  final String? initialSort;
  final String? initialTitle;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  late String? _activeSort;

  @override
  void initState() {
    super.initState();
    _activeSort = widget.initialSort;
  }

  @override
  void didUpdateWidget(SearchScreen old) {
    super.didUpdateWidget(old);
    if (old.initialSort != widget.initialSort) {
      _activeSort = widget.initialSort;
      _query = '';
      _controller.clear();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.initialTitle ?? 'Search';
    final selectedTags = ref.watch(selectedFilterTagsProvider).toList();
    selectedTags.sort();
    final hasSort = _activeSort != null && _activeSort!.isNotEmpty;
    final showPrompt =
        _query.isEmpty && selectedTags.isEmpty && !hasSort;

    final args = SearchArgs(
      query: _query,
      sort: _activeSort,
      tags: selectedTags,
    );
    final results = ref.watch(searchResultsProvider(args));

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search manga by title...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          const TagChipRow(),
          const SizedBox(height: 12),
          Expanded(
            child: showPrompt
                ? const _Prompt()
                : results.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (err, _) => ErrorView(
                error: err,
                onRetry: () =>
                    ref.invalidate(searchResultsProvider(args)),
              ),
              data: (mangas) {
                if (mangas.isEmpty) {
                  return const _NoResults();
                }
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.52,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 20,
                  ),
                  itemCount: mangas.length,
                  itemBuilder: (context, i) =>
                      MangaCard(manga: mangas[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Prompt extends StatelessWidget {
  const _Prompt();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search,
            size: 48,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'Type to search\nor tap a tag',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No results',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Try a different query or remove some filters',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}