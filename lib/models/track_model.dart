import '../core/constants/api_constants.dart';

class TrackModel {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final Duration duration;
  final String? rawStreamUrl;
  final String? category;

  const TrackModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.coverUrl,
    required this.duration,
    this.rawStreamUrl,
    this.category,
  });

  String get streamUrl {
    if (rawStreamUrl != null && rawStreamUrl!.startsWith('http')) {
      return rawStreamUrl!;
    }
    return ApiConstants.trackStream(id);
  }

  String get formattedDuration {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (duration.inHours > 0) {
      return '${duration.inHours}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  factory TrackModel.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['_id'] ?? json['track_id'] ?? '').toString();
    final rawDuration = json['duration'] ?? json['duration_seconds'] ?? 0;

    int seconds = 0;
    if (rawDuration is int) {
      seconds = rawDuration > 10000 ? (rawDuration ~/ 1000) : rawDuration;
    } else if (rawDuration is double) {
      seconds = rawDuration.round();
    } else if (rawDuration is String) {
      seconds = int.tryParse(rawDuration) ?? 0;
    }

    String artistName = 'خواننده ناشناس';
    final artistVal = json['artist'] ?? json['artist_name'] ?? json['singer'];
    if (artistVal is String && artistVal.isNotEmpty) {
      artistName = artistVal;
    } else if (artistVal is Map<String, dynamic>) {
      artistName = (artistVal['name'] ?? artistName).toString();
    }

    String albumName = 'تک‌آهنگ';
    final albumVal = json['album'] ?? json['album_name'];
    if (albumVal is String && albumVal.isNotEmpty) {
      albumName = albumVal;
    } else if (albumVal is Map<String, dynamic>) {
      albumName = (albumVal['title'] ?? albumVal['name'] ?? albumName).toString();
    }

    return TrackModel(
      id: id,
      title: (json['title'] ?? json['name'] ?? 'بدون عنوان').toString(),
      artist: artistName,
      album: albumName,
      coverUrl: (json['cover_url'] ??
              json['coverUrl'] ??
              json['cover'] ??
              json['artwork'] ??
              '')
          .toString(),
      duration: Duration(seconds: seconds),
      rawStreamUrl: (json['stream_url'] ?? json['streamUrl'])?.toString(),
      category: (json['genre'] ?? json['category'])?.toString(),
    );
  }
}
