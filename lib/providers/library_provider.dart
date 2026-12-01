import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/playlist_model.dart';
import '../models/track_model.dart';
import '../services/music_repository.dart';

class LibraryState {
  final List<TrackModel> featuredTracks;
  final List<TrackModel> allTracks;
  final List<PlaylistModel> playlists;
  final List<TrackModel> favorites;

  final bool isHomeLoading;
  final String? homeError;

  final bool isLibraryLoading;
  final String? libraryError;

  final List<TrackModel> searchResults;
  final bool isSearching;
  final String? searchError;
  final String searchQuery;

  const LibraryState({
    this.featuredTracks = const [],
    this.allTracks = const [],
    this.playlists = const [],
    this.favorites = const [],
    this.isHomeLoading = false,
    this.homeError,
    this.isLibraryLoading = false,
    this.libraryError,
    this.searchResults = const [],
    this.isSearching = false,
    this.searchError,
    this.searchQuery = '',
  });

  Set<String> get favoriteIds => favorites.map((t) => t.id).toSet();

  LibraryState copyWith({
    List<TrackModel>? featuredTracks,
    List<TrackModel>? allTracks,
    List<PlaylistModel>? playlists,
    List<TrackModel>? favorites,
    bool? isHomeLoading,
    String? homeError,
    bool clearHomeError = false,
    bool? isLibraryLoading,
    String? libraryError,
    bool clearLibraryError = false,
    List<TrackModel>? searchResults,
    bool? isSearching,
    String? searchError,
    bool clearSearchError = false,
    String? searchQuery,
  }) {
    return LibraryState(
      featuredTracks: featuredTracks ?? this.featuredTracks,
      allTracks: allTracks ?? this.allTracks,
      playlists: playlists ?? this.playlists,
      favorites: favorites ?? this.favorites,
      isHomeLoading: isHomeLoading ?? this.isHomeLoading,
      homeError: clearHomeError ? null : (homeError ?? this.homeError),
      isLibraryLoading: isLibraryLoading ?? this.isLibraryLoading,
      libraryError: clearLibraryError ? null : (libraryError ?? this.libraryError),
      searchResults: searchResults ?? this.searchResults,
      isSearching: isSearching ?? this.isSearching,
      searchError: clearSearchError ? null : (searchError ?? this.searchError),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

final musicRepositoryProvider = Provider<MusicRepository>((ref) => MusicRepository());

final libraryProvider =
    NotifierProvider<LibraryNotifier, LibraryState>(LibraryNotifier.new);

class LibraryNotifier extends Notifier<LibraryState> {
  Timer? _debounce;

  @override
  LibraryState build() {
    ref.onDispose(() => _debounce?.cancel());
    return const LibraryState();
  }

  MusicRepository get _repo => ref.read(musicRepositoryProvider);

  Future<void> loadHome() async {
    state = state.copyWith(isHomeLoading: true, clearHomeError: true);
    try {
      final results = await Future.wait([
        _repo.getFeaturedTracks(),
        _repo.getTracks(),
      ]);
      state = state.copyWith(
        featuredTracks: results[0],
        allTracks: results[1],
        isHomeLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isHomeLoading: false, homeError: e.toString());
    }
  }

  Future<void> loadLibrary() async {
    state = state.copyWith(isLibraryLoading: true, clearLibraryError: true);
    try {
      final results = await Future.wait([
        _repo.getPlaylists(),
        _repo.getFavorites(),
      ]);
      state = state.copyWith(
        playlists: results[0] as List<PlaylistModel>,
        favorites: results[1] as List<TrackModel>,
        isLibraryLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLibraryLoading: false, libraryError: e.toString());
    }
  }

  void searchWithDebounce(String query) {
    _debounce?.cancel();
    state = state.copyWith(searchQuery: query, clearSearchError: true);
    if (query.trim().isEmpty) {
      state = state.copyWith(searchResults: [], isSearching: false);
      return;
    }

    state = state.copyWith(isSearching: true);
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      try {
        final tracks = await _repo.getTracks(query: query);
        state = state.copyWith(searchResults: tracks, isSearching: false);
      } catch (e) {
        state = state.copyWith(isSearching: false, searchError: e.toString());
      }
    });
  }

  Future<void> retrySearch() async {
    if (state.searchQuery.trim().isEmpty) return;
    state = state.copyWith(isSearching: true, clearSearchError: true);
    try {
      final tracks = await _repo.getTracks(query: state.searchQuery);
      state = state.copyWith(searchResults: tracks, isSearching: false);
    } catch (e) {
      state = state.copyWith(isSearching: false, searchError: e.toString());
    }
  }

  Future<void> toggleFavorite(TrackModel track) async {
    final isFav = state.favoriteIds.contains(track.id);
    final prevFavorites = List<TrackModel>.from(state.favorites);

    // Optimistic update
    if (isFav) {
      state = state.copyWith(
        favorites: state.favorites.where((t) => t.id != track.id).toList(),
      );
    } else {
      state = state.copyWith(favorites: [track, ...state.favorites]);
    }

    try {
      if (isFav) {
        await _repo.removeFavorite(track.id);
      } else {
        await _repo.addFavorite(track.id);
      }
    } catch (e) {
      // Rollback on failure
      state = state.copyWith(favorites: prevFavorites);
      rethrow;
    }
  }

  Future<void> createPlaylist(String name, String description) async {
    final created = await _repo.createPlaylist(name: name, description: description);
    state = state.copyWith(playlists: [created, ...state.playlists]);
  }

  Future<void> updatePlaylist(String id, String name, String description) async {
    final updated = await _repo.updatePlaylist(
      id: id,
      name: name,
      description: description,
    );
    state = state.copyWith(
      playlists: state.playlists.map((p) {
        if (p.id != id) return p;
        return p.copyWith(name: updated.name, description: updated.description);
      }).toList(),
    );
  }

  Future<void> deletePlaylist(String id) async {
    await _repo.deletePlaylist(id);
    state = state.copyWith(
      playlists: state.playlists.where((p) => p.id != id).toList(),
    );
  }

  Future<void> addTrackToPlaylist(String playlistId, TrackModel track) async {
    await _repo.addTrackToPlaylist(playlistId: playlistId, trackId: track.id);
    state = state.copyWith(
      playlists: state.playlists.map((p) {
        if (p.id != playlistId) return p;
        if (p.tracks.any((t) => t.id == track.id)) return p;
        return p.copyWith(tracks: [...p.tracks, track]);
      }).toList(),
    );
  }

  Future<void> removeTrackFromPlaylist(String playlistId, String trackId) async {
    await _repo.removeTrackFromPlaylist(playlistId: playlistId, trackId: trackId);
    state = state.copyWith(
      playlists: state.playlists.map((p) {
        if (p.id != playlistId) return p;
        return p.copyWith(
          tracks: p.tracks.where((t) => t.id != trackId).toList(),
        );
      }).toList(),
    );
  }
}
