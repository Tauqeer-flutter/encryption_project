import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/models/models.dart';
import '../../../core/services/services.dart';

class AuthViewModel extends StateNotifier<AsyncValue<UserModel?>> {
  final AuthService _authService;
  final EncryptionService _encryptionService;

  AuthViewModel(this._authService, this._encryptionService) : super(const AsyncValue.loading()) {
    _checkAuthStatus();
  }

  /// Check current authentication status
  Future<void> _checkAuthStatus() async {
    try {
      final isAuth = await _authService.isAuthenticated();
      if (isAuth) {
        final user = await _authService.getCurrentUser();
        state = AsyncValue.data(user);
      } else {
        state = const AsyncValue.data(null);
      }
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Login with email and password
  Future<void> login({required String email, required String password}) async {
    state = const AsyncValue.loading();

    try {
      final request = LoginRequest(email: email, password: password);
      final response = await _authService.login(request);
      
      // Initialize E2EE after successful login
      try {
        await _encryptionService.initializeE2EE();
      } catch (encryptionError) {
        print('Failed to initialize E2EE: $encryptionError');
        // Continue without E2EE - not critical for login
      }
      
      state = AsyncValue.data(response.user);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Register new user
  Future<void> register({
    required String email,
    required String password,
    required String username,
    String? displayName,
  }) async {
    state = const AsyncValue.loading();

    try {
      final request = RegisterRequest(
        email: email,
        password: password,
        username: username,
        displayName: displayName,
      );
      final response = await _authService.register(request);
      
      // Initialize E2EE after successful registration
      try {
        await _encryptionService.initializeE2EE();
      } catch (encryptionError) {
        print('Failed to initialize E2EE: $encryptionError');
        // Continue without E2EE - not critical for registration
      }
      
      state = AsyncValue.data(response.user);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Logout current user
  Future<void> logout() async {
    try {
      await _authService.logout();
      state = const AsyncValue.data(null);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Forgot password
  Future<void> forgotPassword({required String email}) async {
    try {
      final request = ForgotPasswordRequest(email: email);
      await _authService.forgotPassword(request);
    } catch (error) {
      rethrow;
    }
  }

  /// Reset password
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      final request = ResetPasswordRequest(
        token: token,
        newPassword: newPassword,
      );
      await _authService.resetPassword(request);
    } catch (error) {
      rethrow;
    }
  }

  /// Update user profile
  Future<void> updateProfile(UserModel updatedUser) async {
    try {
      final updated = await _authService.updateProfile(updatedUser);
      state = AsyncValue.data(updated);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  /// Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _authService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
    } catch (error) {
      rethrow;
    }
  }

  /// Delete account
  Future<void> deleteAccount() async {
    try {
      await _authService.deleteAccount();
      state = const AsyncValue.data(null);
    } catch (error) {
      rethrow;
    }
  }

  /// Get current user
  UserModel? get currentUser {
    return state.valueOrNull;
  }

  /// Check if user is authenticated
  bool get isAuthenticated {
    return currentUser != null;
  }

  /// Check if authentication is loading
  bool get isLoading {
    return state.isLoading;
  }

  /// Get authentication error
  String? get error {
    return state.hasError ? state.error.toString() : null;
  }
}

/// Providers for dependencies
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio();

  // Add interceptors
  dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: true));

  // Add auth interceptor
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final authService = AuthService(
          dio: Dio(), // Use separate instance to avoid circular dependency
          secureStorage: ref.read(secureStorageProvider),
        );

        final token = await authService.getAccessToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }

        handler.next(options);
      },
      onError: (error, handler) async {
        // Handle token refresh on 401 errors
        if (error.response?.statusCode == 401) {
          try {
            final authService = AuthService(
              dio: Dio(),
              secureStorage: ref.read(secureStorageProvider),
            );

            await authService.refreshToken();

            // Retry the original request
            final clonedRequest = await dio.fetch(error.requestOptions);
            handler.resolve(clonedRequest);
            return;
          } catch (e) {
            // Refresh failed, redirect to login
            ref.read(authViewModelProvider.notifier).logout();
          }
        }

        handler.next(error);
      },
    ),
  );

  return dio;
});

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      // accessibility: KeychainItemAccessibility.first_unlock_this_device,
    ),
  );
});

final encryptionServiceProvider = Provider<EncryptionService>((ref) {
  return EncryptionService(secureStorage: ref.read(secureStorageProvider));
});

final authViewModelProvider = StateNotifierProvider<AuthViewModel, AsyncValue<UserModel?>>((ref) {
  final authService = AuthService(
    dio: ref.read(dioProvider),
    secureStorage: ref.read(secureStorageProvider),
  );
  final encryptionService = ref.read(encryptionServiceProvider);
  return AuthViewModel(authService, encryptionService);
});
