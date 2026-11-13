import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_palette.dart';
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
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;
  String _query = '';
  late String? _activeSort;
  SearchArgs? _lastArgs;

  @override
  void initState() {
    super.initState();
    _activeSort = widget.initialSort;
    _scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(SearchScreen old) {
    super.didUpdateWidget(old);
    if (old.initialSort != widget.initialSort) {
      _activeSort = widget.initialSort;
      _query = '';
      _searchController.clear();
      _scrollToTop();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      if (value.trim() == _query) return;
      setState(() => _query = value.trim());
      _scrollToTop();
    });
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 400) {
      final args = _lastArgs;
      if (args == null) return;
      ref.read(searchPaginationProvider(args).notifier).loadMore();
    }
  }

  SearchArgs _currentArgs() {
    final tags = ref.read(selectedFilterTagsProvider).toList()..sort();
    final nsfw = ref.read(nsfwChipProvider);
    return SearchArgs(
      query: _query,
      sort: _activeSort,
      tags: tags,
      nsfwEnabled: nsfw,
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.initialTitle ?? 'Search';
    // Watch tags + nsfw so the widget rebuilds when either changes.
    // Without these, tapping a tag updates the chip visually but never
    // triggers a search — _currentArgs() keeps returning stale args.
    ref.watch(selectedFilterTagsProvider);
    ref.watch(nsfwChipProvider);
    // Reset scroll when the tag set changes.
    ref.listen<Set<String>>(selectedFilterTagsProvider, (prev, next) {
      if (prev == null) return;
      final prevSorted = prev.toList()..sort();
      final nextSorted = next.toList()..sort();
      if (prevSorted.join(',') != nextSorted.join(',')) {
        _scrollToTop();
      }
    });

    final args = _currentArgs();
    _lastArgs = args;
    final state = ref.watch(searchPaginationProvider(args));

    if (state.initialLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Column(
          children: [
            _buildSearchField(),
            const TagChipRow(),
            const SizedBox(height: 12),
            const Expanded(
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
      );
    }

    if (state.initialError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Column(
          children: [
            _buildSearchField(),
            const TagChipRow(),
            const SizedBox(height: 12),
            Expanded(
              child: ErrorView(
                error: state.initialError!,
                onRetry: () => ref.invalidate(searchPaginationProvider(args)),
              ),
            ),
          ],
        ),
      );
    }

    final showPrompt = args.isEmpty;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          _buildSearchField(),
          const TagChipRow(),
          const SizedBox(height: 12),
          Expanded(
            child: showPrompt
                ? const _Prompt()
                : state.items.isEmpty
                ? const _NoResults()
                : _buildGrid(state, args),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: TextField(
        controller: _searchController,
        onChanged: _onChanged,
        textInputAction: TextInputAction.search,
        decoration: const InputDecoration(
          hintText: 'Search manga by title...',
          prefixIcon: Icon(Icons.search),
        ),
      ),
    );
  }

  Widget _buildGrid(SearchPaginationState state, SearchArgs args) {
    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.52,
              crossAxisSpacing: 16,
              mainAxisSpacing: 20,
            ),
            delegate: SliverChildBuilderDelegate(
                  (context, i) => MangaCard(manga: state.items[i]),
              childCount: state.items.length,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: _buildFooter(state, args),
        ),
      ],
    );
  }

  Widget _buildFooter(SearchPaginationState state, SearchArgs args) {
    if (state.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          children: [
            Text(
              "Couldn't load more",
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => ref
                  .read(searchPaginationProvider(args).notifier)
                  .retryLoadMore(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    if (!state.hasMore && state.items.isNotEmpty) {
      return const SizedBox(height: 32);
    }

    return const SizedBox(height: 32);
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
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 40,
              color: palette.textTertiary,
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