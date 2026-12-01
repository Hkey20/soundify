import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/dio_client.dart';
import '../core/security/biometric_service.dart';
import '../core/security/device_security_service.dart';
import '../core/storage/app_prefs.dart';
import '../core/storage/secure_token_storage.dart';
import '../models/user_model.dart';
import '../services/auth_repository.dart';

enum AuthStatus { initial, unauthenticated, needsBiometric, authenticated }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final bool isLoading;
  final String? error;
  final bool biometricEnabled;
  final DeviceSecurityReport? securityReport;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.isLoading = false,
    this.error,
    this.biometricEnabled = false,
    this.securityReport,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    bool clearUser = false,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool? biometricEnabled,
    DeviceSecurityReport? securityReport,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      securityReport: securityReport ?? this.securityReport,
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    DioClient.instance.onSessionExpired = () {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        clearUser: true,
        error: 'نشست کاربری شما منقضی شده است. لطفاً دوباره وارد شوید.',
      );
    };
    return const AuthState();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> initializeSession() async {
    final security = await DeviceSecurityService.instance.inspectDevice();
    final bioEnabled = await AppPrefs.instance.isBiometricEnabled();
    final hasToken = await SecureTokenStorage.instance.hasTokens();

    if (!hasToken) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        biometricEnabled: bioEnabled,
        securityReport: security,
      );
      return;
    }

    if (bioEnabled) {
      state = state.copyWith(
        status: AuthStatus.needsBiometric,
        biometricEnabled: true,
        securityReport: security,
      );
      return;
    }

    try {
      final user = await _repo.getMe();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        biometricEnabled: bioEnabled,
        securityReport: security,
      );
    } catch (_) {
      final stillHasToken = await SecureTokenStorage.instance.hasTokens();
      state = state.copyWith(
        status: stillHasToken ? AuthStatus.authenticated : AuthStatus.unauthenticated,
        biometricEnabled: bioEnabled,
        securityReport: security,
      );
    }
  }

  Future<bool> loginWithBiometrics() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final ok = await BiometricService.instance.authenticate();
    if (!ok) {
      state = state.copyWith(
        isLoading: false,
        error: 'احراز هویت بیومتریک ناموفق بود.',
      );
      return false;
    }

    try {
      final user = await _repo.getMe();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.login(email: email, password: password);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.register(name: name, email: email, password: password);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> requestOtp(String email) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.requestOtp(email);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> verifyOtp(String email, String code) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.verifyOtp(email: email, code: code);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> requestPasswordReset(String email) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.requestPasswordReset(email);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> confirmPasswordReset(
    String email,
    String code,
    String newPassword,
  ) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.confirmPasswordReset(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> toggleBiometric(bool enable) async {
    if (enable) {
      final available = await BiometricService.instance.isAvailable();
      if (!available) {
        state = state.copyWith(
          error: 'این دستگاه از احراز هویت بیومتریک پشتیبانی نمی‌کند.',
        );
        return false;
      }
      final verified = await BiometricService.instance.authenticate(
        reason: 'تأیید اثر انگشت یا چهره برای فعال‌سازی ورود بیومتریک',
      );
      if (!verified) return false;
    }
    await AppPrefs.instance.setBiometricEnabled(enable);
    state = state.copyWith(biometricEnabled: enable, clearError: true);
    return true;
  }

  Future<void> refreshSecurityReport() async {
    final report = await DeviceSecurityService.instance.inspectDevice();
    state = state.copyWith(securityReport: report);
  }

  Future<void> logout() async {
    await SecureTokenStorage.instance.clearTokens();
    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      clearUser: true,
      clearError: true,
    );
  }
}
