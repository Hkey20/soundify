import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/audio_provider.dart';
import '../../providers/library_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/state_views.dart';
import '../widgets/track_tile.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedCategory = 'همه';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(libraryProvider);

    final categories = <String>{
      'همه',
      ...state.allTracks
          .map((t) => t.category)
          .whereType<String>()
          .where((c) => c.trim().isNotEmpty),
    }.toList();

    final filteredTracks = _selectedCategory == 'همه'
        ? state.allTracks
        : state.allTracks.where((t) => t.category == _selectedCategory).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Soundify')),
      body: Builder(
        builder: (_) {
          if (state.isHomeLoading && state.allTracks.isEmpty) {
            return const LoadingView();
          }
          if (state.homeError != null && state.allTracks.isEmpty) {
            return ErrorRetryView(
              message: state.homeError!,
              onRetry: () => ref.read(libraryProvider.notifier).loadHome(),
            );
          }
          if (state.allTracks.isEmpty && state.featuredTracks.isEmpty) {
            return const EmptyView(
              title: 'هنوز هیچ آهنگی در سرور ثبت نشده است',
            );
          }

          return RefreshIndicator(
            color: AppTheme.primary,
            onRefresh: () => ref.read(libraryProvider.notifier).loadHome(),
            child: ListView(
              children: [
                if (state.featuredTracks.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Text(
                      'آهنگ‌های منتخب',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  SizedBox(
                    height: 190,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: state.featuredTracks.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) {
                        final track = state.featuredTracks[i];
                        return GestureDetector(
                          onTap: () => ref
                              .read(audioProvider.notifier)
                              .playQueue(state.featuredTracks, startIndex: i),
                          child: SizedBox(
                            width: 136,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: SizedBox(
                                    width: 136,
                                    height: 136,
                                    child: track.coverUrl.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: track.coverUrl,
                                            fit: BoxFit.cover,
                                          )
                                        : Container(
                                            color: AppTheme.surfaceLight,
                                            child: const Icon(Icons.music_note, size: 42),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (categories.length > 1) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = categories[i];
                        final selected = _selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: selected,
                          selectedColor: AppTheme.primary,
                          labelStyle: TextStyle(
                            color: selected ? Colors.black : AppTheme.textPrimary,
                          ),
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                        );
                      },
                    ),
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'همه آهنگ‌ها',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                ...List.generate(
                  filteredTracks.length,
                  (i) => TrackTile(
                    track: filteredTracks[i],
                    queue: filteredTracks,
                    index: i,
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}
