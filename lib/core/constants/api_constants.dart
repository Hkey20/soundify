class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://soundify.easyfound.ir/api/v1';

  // Auth
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String otpRequest = '/auth/otp/request';
  static const String otpVerify = '/auth/otp/verify';
  static const String passwordResetRequest = '/auth/password/reset/request';
  static const String passwordResetConfirm = '/auth/password/reset/confirm';
  static const String refreshToken = '/auth/token/refresh';

  // Users
  static const String userMe = '/users/me';

  // Tracks
  static const String tracks = '/tracks';
  static const String featuredTracks = '/tracks/featured';
  static String trackStream(String id) => '$baseUrl/tracks/$id/stream';

  // Playlists
  static const String playlists = '/playlists';
  static String playlistById(String id) => '/playlists/$id';
  static String playlistTracks(String id) => '/playlists/$id/tracks';
  static String playlistTrackItem(String playlistId, String trackId) =>
      '/playlists/$playlistId/tracks/$trackId';

  // Favorites
  static const String favorites = '/favorites';
  static String favoriteById(String trackId) => '/favorites/$trackId';
}
