import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/playlist_model.dart';
import '../../providers/library_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/state_views.dart';
import '../widgets/track_tile.dart';
import 'playlist_detail_screen.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(libraryProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('کتابخانه من'),
          bottom: const TabBar(
            indicatorColor: AppTheme.primary,
            tabs: [
              Tab(text: 'پلی‌لیست‌ها'),
              Tab(text: 'علاقه‌مندی‌ها'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.black,
          onPressed: () => _showPlaylistDialog(context, ref),
          child: const Icon(Icons.add_rounded),
        ),
        body: Builder(
          builder: (_) {
            if (state.isLibraryLoading &&
                state.playlists.isEmpty &&
                state.favorites.isEmpty) {
              return const LoadingView();
            }
            if (state.libraryError != null &&
                state.playlists.isEmpty &&
                state.favorites.isEmpty) {
              return ErrorRetryView(
                message: state.libraryError!,
                onRetry: () => ref.read(libraryProvider.notifier).loadLibrary(),
              );
            }

            return TabBarView(
              children: [
                // Playlists Tab
                RefreshIndicator(
                  color: AppTheme.primary,
                  onRefresh: () => ref.read(libraryProvider.notifier).loadLibrary(),
                  child: state.playlists.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 100),
                            EmptyView(
                              icon: Icons.queue_music_rounded,
                              title: 'پلی‌لیستی ندارید',
                              subtitle: 'با دکمه + اولین پلی‌لیست خود را بسازید.',
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: state.playlists.length,
                          itemBuilder: (_, i) {
                            final pl = state.playlists[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: AppTheme.surfaceLight,
                                  child: Icon(
                                    Icons.queue_music_rounded,
                                    color: AppTheme.primary,
                                  ),
                                ),
                                title: Text(
                                  pl.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  pl.description.isNotEmpty
                                      ? '${pl.description} (${pl.tracks.length} قطعه)'
                                      : '${pl.tracks.length} قطعه',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        PlaylistDetailScreen(playlistId: pl.id),
                                  ),
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (action) async {
                                    if (action == 'edit') {
                                      _showPlaylistDialog(context, ref, existing: pl);
                                    } else if (action == 'delete') {
                                      try {
                                        await ref
                                            .read(libraryProvider.notifier)
                                            .deletePlaylist(pl.id);
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(e.toString())),
                                          );
                                        }
                                      }
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('ویرایش نام / توضیحات'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('حذف پلی‌لیست'),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),

                // Favorites Tab
                RefreshIndicator(
                  color: AppTheme.primary,
                  onRefresh: () => ref.read(libraryProvider.notifier).loadLibrary(),
                  child: state.favorites.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 100),
                            EmptyView(
                              icon: Icons.favorite_border_rounded,
                              title: 'هنوز آهنگی را لایک نکرده‌اید',
                            ),
                          ],
                        )
                      : ListView.builder(
                          itemCount: state.favorites.length,
                          itemBuilder: (_, i) => TrackTile(
                            track: state.favorites[i],
                            queue: state.favorites,
                            index: i,
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showPlaylistDialog(
    BuildContext context,
    WidgetRef ref, {
    PlaylistModel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(existing == null ? 'پلی‌لیست جدید' : 'ویرایش پلی‌لیست'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'نام پلی‌لیست'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'توضیحات (اختیاری)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف'),
          ),
          TextButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              try {
                if (existing == null) {
                  await ref
                      .read(libraryProvider.notifier)
                      .createPlaylist(name, descCtrl.text.trim());
                } else {
                  await ref
                      .read(libraryProvider.notifier)
                      .updatePlaylist(existing.id, name, descCtrl.text.trim());
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
  }
}
