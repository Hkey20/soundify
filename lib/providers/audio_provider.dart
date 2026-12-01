import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../models/track_model.dart';

class AudioPlayerState {
  final List<TrackModel> queue;
  final int currentIndex;
  final bool isPlaying;
  final bool isBuffering;
  final Duration position;
  final Duration duration;
  final String? error;

  const AudioPlayerState({
    this.queue = const [],
    this.currentIndex = -1,
    this.isPlaying = false,
    this.isBuffering = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.error,
  });

  TrackModel? get currentTrack =>
      (currentIndex >= 0 && currentIndex < queue.length)
          ? queue[currentIndex]
          : null;

  bool get hasPrevious => currentIndex > 0;
  bool get hasNext => currentIndex >= 0 && currentIndex < queue.length - 1;

  AudioPlayerState copyWith({
    List<TrackModel>? queue,
    int? currentIndex,
    bool? isPlaying,
    bool? isBuffering,
    Duration? position,
    Duration? duration,
    String? error,
    bool clearError = false,
  }) {
    return AudioPlayerState(
      queue: queue ?? this.queue,
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final audioProvider =
    NotifierProvider<AudioPlayerNotifier, AudioPlayerState>(AudioPlayerNotifier.new);

class AudioPlayerNotifier extends Notifier<AudioPlayerState> {
  late final AudioPlayer _player;
  final List<StreamSubscription<dynamic>> _subs = [];

  @override
  AudioPlayerState build() {
    _player = AudioPlayer();

    _subs.add(
      _player.currentIndexStream.listen((idx) {
        if (idx != null && idx < state.queue.length) {
          state = state.copyWith(currentIndex: idx);
        }
      }),
    );

    _subs.add(
      _player.positionStream.listen((pos) {
        state = state.copyWith(position: pos);
      }),
    );

    _subs.add(
      _player.durationStream.listen((dur) {
        if (dur != null) {
          state = state.copyWith(duration: dur);
        }
      }),
    );

    _subs.add(
      _player.playerStateStream.listen((ps) {
        final buffering = ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering;
        state = state.copyWith(
          isPlaying: ps.playing,
          isBuffering: buffering,
        );
      }),
    );

    _subs.add(
      _player.errorStream.listen((err) {
        state = state.copyWith(error: 'خطا در پخش صوت: ${err.message}');
      }),
    );

    ref.onDispose(() {
      for (final sub in _subs) {
        sub.cancel();
      }
      _player.dispose();
    });

    return const AudioPlayerState();
  }

  Future<void> playQueue(List<TrackModel> tracks, {int startIndex = 0}) async {
    if (tracks.isEmpty) return;

    state = state.copyWith(
      queue: tracks,
      currentIndex: startIndex,
      clearError: true,
      position: Duration.zero,
      duration: tracks[startIndex].duration,
    );

    try {
      final sources = tracks.map((track) {
        return AudioSource.uri(
          Uri.parse(track.streamUrl),
          tag: MediaItem(
            id: track.id,
            title: track.title,
            artist: track.artist,
            album: track.album,
            duration: track.duration,
            artUri: track.coverUrl.isNotEmpty
                ? Uri.tryParse(track.coverUrl)
                : null,
          ),
        );
      }).toList();

      await _player.setAudioSources(
        sources,
        initialIndex: startIndex,
        initialPosition: Duration.zero,
      );
      await _player.play();
    } catch (e) {
      state = state.copyWith(error: 'امکان پخش این قطعه وجود ندارد.');
    }
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> next() async {
    if (_player.hasNext) {
      await _player.seekToNext();
      await _player.play();
    }
  }

  Future<void> previous() async {
    if (_player.position.inSeconds > 3) {
      await _player.seek(Duration.zero);
    } else if (_player.hasPrevious) {
      await _player.seekToPrevious();
      await _player.play();
    }
  }
}
