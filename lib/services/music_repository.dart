import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/playlist_model.dart';
import '../models/track_model.dart';

class MusicRepository {
  final Dio _dio = DioClient.instance.dio;

  Future<List<TrackModel>> getTracks({String? query}) async {
    try {
      final res = await _dio.get(
        ApiConstants.tracks,
        queryParameters:
            (query != null && query.trim().isNotEmpty) ? {'q': query.trim()} : null,
      );
      return _parseTracksList(res.data);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<List<TrackModel>> getFeaturedTracks() async {
    try {
      final res = await _dio.get(ApiConstants.featuredTracks);
      return _parseTracksList(res.data);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<List<PlaylistModel>> getPlaylists() async {
    try {
      final res = await _dio.get(ApiConstants.playlists);
      final list = _extractList(res.data, ['playlists', 'items', 'data']);
      return list
          .whereType<Map<String, dynamic>>()
          .map(PlaylistModel.fromJson)
          .toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<PlaylistModel> createPlaylist({
    required String name,
    String description = '',
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.playlists,
        data: {'name': name, 'description': description},
      );
      final map = _extractMap(res.data, 'playlist');
      return PlaylistModel.fromJson(map);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<PlaylistModel> updatePlaylist({
    required String id,
    required String name,
    String description = '',
  }) async {
    try {
      Response res;
      try {
        res = await _dio.patch(
          ApiConstants.playlistById(id),
          data: {'name': name, 'description': description},
        );
      } on DioException catch (e) {
        if (e.response?.statusCode == 404 || e.response?.statusCode == 405) {
          res = await _dio.put(
            ApiConstants.playlistById(id),
            data: {'name': name, 'description': description},
          );
        } else {
          rethrow;
        }
      }
      final map = _extractMap(res.data, 'playlist');
      if (map.isEmpty) {
        return PlaylistModel(
          id: id,
          name: name,
          description: description,
          tracks: const [],
        );
      }
      return PlaylistModel.fromJson(map);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> deletePlaylist(String id) async {
    try {
      await _dio.delete(ApiConstants.playlistById(id));
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> addTrackToPlaylist({
    required String playlistId,
    required String trackId,
  }) async {
    try {
      await _dio.post(
        ApiConstants.playlistTracks(playlistId),
        data: {'track_id': trackId, 'trackId': trackId},
      );
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> removeTrackFromPlaylist({
    required String playlistId,
    required String trackId,
  }) async {
    try {
      await _dio.delete(ApiConstants.playlistTrackItem(playlistId, trackId));
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<List<TrackModel>> getFavorites() async {
    try {
      final res = await _dio.get(ApiConstants.favorites);
      return _parseTracksList(res.data);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> addFavorite(String trackId) async {
    try {
      await _dio.post(
        ApiConstants.favorites,
        data: {'track_id': trackId, 'trackId': trackId},
      );
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> removeFavorite(String trackId) async {
    try {
      await _dio.delete(ApiConstants.favoriteById(trackId));
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  List<TrackModel> _parseTracksList(dynamic raw) {
    final list = _extractList(raw, ['tracks', 'favorites', 'items', 'data']);
    return list.whereType<Map<String, dynamic>>().map((item) {
      final map = item['track'] is Map<String, dynamic>
          ? item['track'] as Map<String, dynamic>
          : item;
      return TrackModel.fromJson(map);
    }).toList();
  }

  List<dynamic> _extractList(dynamic raw, List<String> keys) {
    if (raw is List) return raw;
    if (raw is Map<String, dynamic>) {
      for (final k in keys) {
        if (raw[k] is List) return raw[k] as List;
      }
      if (raw['data'] is Map<String, dynamic>) {
        return _extractList(raw['data'], keys);
      }
    }
    return [];
  }

  Map<String, dynamic> _extractMap(dynamic raw, String key) {
    if (raw is Map<String, dynamic>) {
      if (raw[key] is Map<String, dynamic>) {
        return raw[key] as Map<String, dynamic>;
      }
      if (raw['data'] is Map<String, dynamic>) {
        return _extractMap(raw['data'], key);
      }
      return raw;
    }
    return {};
  }
}
