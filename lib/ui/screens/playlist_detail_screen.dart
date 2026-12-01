import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/audio_provider.dart';
import '../../providers/library_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/state_views.dart';
import '../widgets/track_tile.dart';

class PlaylistDetailScreen extends ConsumerWidget {
  final String playlistId;
  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(libraryProvider.select((s) => s.playlists));
    final playlist = playlists.where((p) => p.id == playlistId).firstOrNull;

    if (playlist == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyView(title: 'پلی‌لیست یافت نشد'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(playlist.name)),
      body: Column(
        children: [
          if (playlist.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                playlist.description,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          if (playlist.tracks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ElevatedButton.icon(
                onPressed: () => ref
                    .read(audioProvider.notifier)
                    .playQueue(playlist.tracks, startIndex: 0),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('پخش همه قطعات'),
              ),
            ),
          Expanded(
            child: playlist.tracks.isEmpty
                ? const EmptyView(
                    title: 'این پلی‌لیست خالی است',
                    subtitle: 'از صفحه خانه یا جستجو آهنگ اضافه کنید.',
                  )
                : ListView.builder(
                    itemCount: playlist.tracks.length,
                    itemBuilder: (_, i) {
                      final track = playlist.tracks[i];
                      return TrackTile(
                        track: track,
                        queue: playlist.tracks,
                        index: i,
                        trailingExtra: IconButton(
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            color: AppTheme.danger,
                          ),
                          onPressed: () async {
                            try {
                              await ref
                                  .read(libraryProvider.notifier)
                                  .removeTrackFromPlaylist(playlist.id, track.id);
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())),
                                );
                              }
                            }
                          },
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
