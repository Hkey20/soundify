import 'track_model.dart';

class PlaylistModel {
  final String id;
  final String name;
  final String description;
  final List<TrackModel> tracks;

  const PlaylistModel({
    required this.id,
    required this.name,
    required this.description,
    required this.tracks,
  });

  PlaylistModel copyWith({
    String? name,
    String? description,
    List<TrackModel>? tracks,
  }) {
    return PlaylistModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      tracks: tracks ?? this.tracks,
    );
  }

  factory PlaylistModel.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'] ?? json['items'] ?? [];
    final parsedTracks = <TrackModel>[];
    if (rawTracks is List) {
      for (final item in rawTracks) {
        if (item is Map<String, dynamic>) {
          final trackMap =
              item['track'] is Map<String, dynamic> ? item['track'] as Map<String, dynamic> : item;
          parsedTracks.add(TrackModel.fromJson(trackMap));
        }
      }
    }

    return PlaylistModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? json['title'] ?? 'پلی‌لیست بدون نام').toString(),
      description: (json['description'] ?? '').toString(),
      tracks: parsedTracks,
    );
  }
}
