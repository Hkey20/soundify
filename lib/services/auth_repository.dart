import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../core/storage/secure_token_storage.dart';
import '../models/user_model.dart';

class AuthRepository {
  final Dio _dio = DioClient.instance.dio;

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.register,
        data: {'name': name, 'email': email, 'password': password},
      );
      await _persistTokensFromResponse(res.data);
      return await fetchMeOrFallback(res.data, fallbackName: name, fallbackEmail: email);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.login,
        data: {'email': email, 'password': password},
      );
      await _persistTokensFromResponse(res.data);
      return await fetchMeOrFallback(res.data, fallbackEmail: email);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> requestOtp(String email) async {
    try {
      await _dio.post(ApiConstants.otpRequest, data: {'email': email});
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<UserModel> verifyOtp({
    required String email,
    required String code,
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.otpVerify,
        data: {'email': email, 'code': code, 'otp': code},
      );
      await _persistTokensFromResponse(res.data);
      return await fetchMeOrFallback(res.data, fallbackEmail: email);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> requestPasswordReset(String email) async {
    try {
      await _dio.post(
        ApiConstants.passwordResetRequest,
        data: {'email': email},
      );
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _dio.post(
        ApiConstants.passwordResetConfirm,
        data: {
          'email': email,
          'code': code,
          'otp': code,
          'new_password': newPassword,
          'password': newPassword,
        },
      );
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<UserModel> getMe() async {
    try {
      final res = await _dio.get(ApiConstants.userMe);
      final data = _unwrapMap(res.data);
      return UserModel.fromJson(data);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<UserModel> fetchMeOrFallback(
    dynamic rawData, {
    String fallbackName = 'کاربر Soundify',
    String fallbackEmail = '',
  }) async {
    try {
      return await getMe();
    } catch (_) {
      final data = _unwrapMap(rawData);
      if (data.containsKey('user') || data.containsKey('email')) {
        return UserModel.fromJson(data);
      }
      return UserModel(id: '0', name: fallbackName, email: fallbackEmail);
    }
  }

  Future<void> _persistTokensFromResponse(dynamic raw) async {
    final data = _unwrapMap(raw);
    final access =
        (data['access_token'] ?? data['accessToken'] ?? data['token'])?.toString();
    final refresh =
        (data['refresh_token'] ?? data['refreshToken'] ?? '')?.toString() ?? '';

    if (access != null && access.isNotEmpty) {
      await SecureTokenStorage.instance.saveTokens(
        accessToken: access,
        refreshToken: refresh,
      );
    }
  }

  Map<String, dynamic> _unwrapMap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is Map<String, dynamic>) {
        return raw['data'] as Map<String, dynamic>;
      }
      return raw;
    }
    return {};
  }
}
