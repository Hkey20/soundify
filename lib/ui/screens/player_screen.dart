import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/audio_provider.dart';
import '../../providers/library_provider.dart';
import '../theme/app_theme.dart';

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioProvider);
    final track = audio.currentTrack;
    final isFav = track != null &&
        ref.watch(libraryProvider.select((s) => s.favoriteIds.contains(track.id)));

    if (track == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('هیچ قطعه‌ای در حال پخش نیست')),
      );
    }

    final totalMs = audio.duration.inMilliseconds > 0
        ? audio.duration.inMilliseconds.toDouble()
        : max(1.0, track.duration.inMilliseconds.toDouble());
    final currentMs = audio.position.inMilliseconds.toDouble().clamp(0.0, totalMs);

    return Scaffold(
      appBar: AppBar(
        title: const Text('در حال پخش'),
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              const Spacer(),
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  width: 280,
                  height: 280,
                  child: track.coverUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: track.coverUrl,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          color: AppTheme.surfaceLight,
                          child: const Icon(
                            Icons.music_note_rounded,
                            size: 96,
                            color: AppTheme.primary,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
              _EqualizerVisualizer(isPlaying: audio.isPlaying),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${track.artist} • ${track.album}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: isFav ? AppTheme.primary : AppTheme.textSecondary,
                      size: 30,
                    ),
                    onPressed: () =>
                        ref.read(libraryProvider.notifier).toggleFavorite(track),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  children: [
                    Slider(
                      value: currentMs,
                      max: totalMs,
                      activeColor: AppTheme.primary,
                      inactiveColor: Colors.white24,
                      onChanged: (val) => ref
                          .read(audioProvider.notifier)
                          .seek(Duration(milliseconds: val.round())),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(audio.position),
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            _formatDuration(
                              audio.duration > Duration.zero
                                  ? audio.duration
                                  : track.duration,
                            ),
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      iconSize: 40,
                      icon: const Icon(Icons.skip_previous_rounded),
                      onPressed: () =>
                          ref.read(audioProvider.notifier).previous(),
                    ),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: AppTheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: audio.isBuffering
                          ? const Padding(
                              padding: EdgeInsets.all(20),
                              child: CircularProgressIndicator(
                                color: Colors.black,
                                strokeWidth: 3,
                              ),
                            )
                          : IconButton(
                              iconSize: 42,
                              color: Colors.black,
                              icon: Icon(
                                audio.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              onPressed: () => ref
                                  .read(audioProvider.notifier)
                                  .togglePlayPause(),
                            ),
                    ),
                    IconButton(
                      iconSize: 40,
                      icon: const Icon(Icons.skip_next_rounded),
                      onPressed: audio.hasNext
                          ? () => ref.read(audioProvider.notifier).next()
                          : null,
                    ),
                  ],
                ),
              ),
              if (audio.error != null) ...[
                const SizedBox(height: 8),
                Text(
                  audio.error!,
                  style: const TextStyle(color: AppTheme.danger, fontSize: 12),
                ),
              ],
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _EqualizerVisualizer extends StatefulWidget {
  final bool isPlaying;
  const _EqualizerVisualizer({required this.isPlaying});

  @override
  State<_EqualizerVisualizer> createState() => _EqualizerVisualizerState();
}

class _EqualizerVisualizerState extends State<_EqualizerVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    if (widget.isPlaying) _ctrl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _EqualizerVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.isPlaying && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(14, (i) {
              final factor = widget.isPlaying
                  ? (0.25 + 0.75 * ((sin(_ctrl.value * pi * 2 + i * 0.7) + 1) / 2))
                  : 0.2;
              return Container(
                width: 5,
                height: 32 * factor,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i.isEven ? AppTheme.primary : AppTheme.secondary,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
