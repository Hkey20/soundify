import 'dart:ui';
import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../storage/secure_token_storage.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class DioClient {
  DioClient._();
  static final DioClient instance = DioClient._();

  VoidCallback? onSessionExpired;

  late final Dio _refreshDio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json'
      },
    ),
  );

  late final Dio dio = _createDio();

  Dio _createDio() {
    final client = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    client.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await SecureTokenStorage.instance.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final path = error.requestOptions.path;
          final alreadyRetried = error.requestOptions.extra['_retried'] == true;

          final isAuthEndpoint = path.contains('/auth/login') ||
              path.contains('/auth/register') ||
              path.contains('/auth/token/refresh') ||
              path.contains('/auth/otp/');

          if (statusCode == 401 && !alreadyRetried && !isAuthEndpoint) {
            final refreshed = await _tryRefreshToken();
            if (refreshed) {
              final newAccess =
                  await SecureTokenStorage.instance.getAccessToken();
              final retryOptions = error.requestOptions;
              retryOptions.extra['_retried'] = true;
              retryOptions.headers['Authorization'] = 'Bearer $newAccess';
              try {
                final response = await client.fetch(retryOptions);
                return handler.resolve(response);
              } on DioException catch (retryErr) {
                return handler.next(retryErr);
              }
            } else {
              await SecureTokenStorage.instance.clearTokens();
              onSessionExpired?.call();
            }
          }
          handler.next(error);
        },
      ),
    );

    return client;
  }

  Future<bool> _tryRefreshToken() async {
    try {
      final refreshToken = await SecureTokenStorage.instance.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final response = await _refreshDio.post(
        ApiConstants.refreshToken,
        data: {
          'refresh_token': refreshToken,
          'refreshToken': refreshToken,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $refreshToken'},
        ),
      );

      final data = _unwrap(response.data);
      final newAccess =
          (data['access_token'] ?? data['accessToken'] ?? data['token'])
              ?.toString();
      final newRefresh =
          (data['refresh_token'] ?? data['refreshToken'])?.toString();

      if (newAccess == null || newAccess.isEmpty) return false;

      if (newRefresh != null && newRefresh.isNotEmpty) {
        await SecureTokenStorage.instance.saveTokens(
          accessToken: newAccess,
          refreshToken: newRefresh,
        );
      } else {
        await SecureTokenStorage.instance.saveAccessToken(newAccess);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is Map<String, dynamic>) {
        return raw['data'] as Map<String, dynamic>;
      }
      return raw;
    }
    return {};
  }

  static ApiException mapError(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return ApiException(
              'زمان ارتباط با سرور به پایان رسید. دوباره تلاش کنید.');
        case DioExceptionType.connectionError:
          return ApiException('عدم دسترسی به اینترنت یا سرور.');
        case DioExceptionType.badResponse:
          final code = error.response?.statusCode;
          final body = error.response?.data;
          String msg = 'خطایی از سمت سرور رخ داد.';
          if (body is Map<String, dynamic>) {
            final serverMsg =
                body['message'] ?? body['error'] ?? body['detail'];
            if (serverMsg is String && serverMsg.trim().isNotEmpty) {
              msg = serverMsg;
            }
          }
          return ApiException(msg, statusCode: code);
        default:
          return ApiException('خطای غیرمنتظره شبکه رخ داد.');
      }
    }
    return ApiException('خطای ناشناخته رخ داد.');
  }
}
