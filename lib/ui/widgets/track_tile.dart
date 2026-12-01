import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/track_model.dart';
import '../../providers/audio_provider.dart';
import '../../providers/library_provider.dart';
import '../theme/app_theme.dart';

class TrackTile extends ConsumerWidget {
  final TrackModel track;
  final List<TrackModel> queue;
  final int index;
  final Widget? trailingExtra;

  const TrackTile({
    super.key,
    required this.track,
    required this.queue,
    required this.index,
    this.trailingExtra,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTrack = ref.watch(audioProvider.select((s) => s.currentTrack));
    final isPlaying = ref.watch(audioProvider.select((s) => s.isPlaying));
    final isActive = currentTrack?.id == track.id;
    final isFav =
        ref.watch(libraryProvider.select((s) => s.favoriteIds.contains(track.id)));

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: () => ref.read(audioProvider.notifier).playQueue(queue, startIndex: index),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 52,
          height: 52,
          child: track.coverUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: track.coverUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => _coverPlaceholder(),
                  errorWidget: (_, __, ___) => _coverPlaceholder(),
                )
              : _coverPlaceholder(),
        ),
      ),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: isActive ? AppTheme.primary : AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        '${track.artist} • ${track.album} • ${track.formattedDuration}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isActive && isPlaying)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(Icons.equalizer_rounded, color: AppTheme.primary, size: 20),
            ),
          IconButton(
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? AppTheme.primary : AppTheme.textSecondary,
            ),
            onPressed: () async {
              try {
                await ref.read(libraryProvider.notifier).toggleFavorite(track);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.playlist_add_rounded, color: AppTheme.textSecondary),
            onPressed: () => _showAddToPlaylistSheet(context, ref, track),
          ),
          if (trailingExtra != null) trailingExtra!,
        ],
      ),
    );
  }

  Widget _coverPlaceholder() {
    return Container(
      color: AppTheme.surfaceLight,
      child: const Icon(Icons.music_note_rounded, color: AppTheme.textSecondary),
    );
  }

  Future<void> _showAddToPlaylistSheet(
    BuildContext context,
    WidgetRef ref,
    TrackModel track,
  ) async {
    final playlists = ref.read(libraryProvider).playlists;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        if (playlists.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'ابتدا از بخش کتابخانه یک پلی‌لیست بسازید.',
              textAlign: TextAlign.center,
            ),
          );
        }
        return ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'افزودن به پلی‌لیست',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            ...playlists.map(
              (pl) => ListTile(
                leading: const Icon(Icons.queue_music_rounded, color: AppTheme.primary),
                title: Text(pl.name),
                subtitle: Text('${pl.tracks.length} قطعه'),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    await ref
                        .read(libraryProvider.notifier)
                        .addTrackToPlaylist(pl.id, track);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('به "${pl.name}" اضافه شد')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString())),
                      );
                    }
                  }
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
