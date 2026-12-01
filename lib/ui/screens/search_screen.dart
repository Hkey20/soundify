import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/library_provider.dart';
import '../widgets/state_views.dart';
import '../widgets/track_tile.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(libraryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('جستجو')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _ctrl,
              onChanged: (val) =>
                  ref.read(libraryProvider.notifier).searchWithDebounce(val),
              decoration: InputDecoration(
                hintText: 'نام آهنگ یا خواننده را بنویسید...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _ctrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _ctrl.clear();
                          ref.read(libraryProvider.notifier).searchWithDebounce('');
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: Builder(
              builder: (_) {
                if (state.searchQuery.trim().isEmpty) {
                  return const EmptyView(
                    icon: Icons.manage_search_rounded,
                    title: 'جستجوی آنلاین موسیقی',
                    subtitle: 'نام اثر یا خواننده مورد نظر خود را وارد کنید.',
                  );
                }
                if (state.isSearching) {
                  return const LoadingView(message: 'در حال جستجو...');
                }
                if (state.searchError != null) {
                  return ErrorRetryView(
                    message: state.searchError!,
                    onRetry: () => ref.read(libraryProvider.notifier).retrySearch(),
                  );
                }
                if (state.searchResults.isEmpty) {
                  return const EmptyView(
                    title: 'نتیجه‌ای پیدا نشد',
                    subtitle: 'عبارت دیگری را امتحان کنید.',
                  );
                }
                return ListView.builder(
                  itemCount: state.searchResults.length,
                  itemBuilder: (_, i) => TrackTile(
                    track: state.searchResults[i],
                    queue: state.searchResults,
                    index: i,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
