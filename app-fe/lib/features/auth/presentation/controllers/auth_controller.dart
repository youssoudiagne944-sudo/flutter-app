import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';


import '../../../../core/api/dio_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../data/datasources/auth_clerk_datasource.dart';  // ← nuovo
import '../../data/datasources/auth_mock_datasource.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_pending_verification.dart'; // ← nuovo
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';

// ← era: const bool useMockAuth = true;
enum AuthMode { mock, clerk, remote }
const AuthMode currentAuthMode = AuthMode.clerk;

final secureStorageProvider = Provider<SecureStorage>((ref) {
  return SecureStorageImpl();
});

final dioProvider = Provider<Dio>((ref) {
  return DioClient.create(secureStorage: ref.watch(secureStorageProvider));
});

// ← era: if (useMockAuth) return Mock else return Remote
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  switch (currentAuthMode) {
    case AuthMode.mock:
      return AuthMockDataSource();
    case AuthMode.clerk:
      return AuthClerkDataSource();
    case AuthMode.remote:
      return AuthRemoteDataSourceImpl(dio: ref.watch(dioProvider));
  }
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(ref.watch(authRepositoryProvider));
});

final registerUseCaseProvider = Provider<RegisterUseCase>((ref) {
  return RegisterUseCase(ref.watch(authRepositoryProvider));
});

final forgotPasswordUseCaseProvider = Provider<ForgotPasswordUseCase>((ref) {
  return ForgotPasswordUseCase(ref.watch(authRepositoryProvider));
});

final logoutUseCaseProvider = Provider<LogoutUseCase>((ref) {
  return LogoutUseCase(ref.watch(authRepositoryProvider));
});

final getCurrentUserUseCaseProvider = Provider<GetCurrentUserUseCase>((ref) {
  return GetCurrentUserUseCase(ref.watch(authRepositoryProvider));
});

class AuthState {
  final bool isLoading;
  final AuthSession? session;
  final AuthPendingVerification? pendingVerification; // ← nuovo
  final String? errorMessage;
  final bool resetPasswordEmailSent;

  const AuthState({
    this.isLoading = false,
    this.session,
    this.pendingVerification,                         // ← nuovo
    this.errorMessage,
    this.resetPasswordEmailSent = false,
  });

  AuthState copyWith({
    bool? isLoading,
    AuthSession? session,
    AuthPendingVerification? pendingVerification,     // ← nuovo
    String? errorMessage,
    bool? resetPasswordEmailSent,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      session: session ?? this.session,
      pendingVerification: pendingVerification ?? this.pendingVerification, // ← nuovo
      errorMessage: errorMessage,
      resetPasswordEmailSent:
          resetPasswordEmailSent ?? this.resetPasswordEmailSent,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final Ref ref;

  AuthController(this.ref) : super(const AuthState());

  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      resetPasswordEmailSent: false,
    );

    try {
      final session = await ref.read(loginUseCaseProvider)(
        email: email,
        password: password,
      );

      state = state.copyWith(isLoading: false, session: session);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Email o password non corretti.',
      );
    }
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
  }) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      resetPasswordEmailSent: false,
    );

    try {
      final pending = await ref.read(registerUseCaseProvider)(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
        role: role,
      );

      // ← era: session: session
      state = state.copyWith(isLoading: false, pendingVerification: pending);
   } catch (e, stack) {  // ← era catch (_)
  debugPrint('[AUTH-ERROR] $e');
  debugPrint('[AUTH-ERROR] $stack');
  state = state.copyWith(
    isLoading: false,
    errorMessage: 'Registrazione non riuscita. Riprova.',
  );
}
  }

  Future<void> forgotPassword({required String email}) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      resetPasswordEmailSent: false,
    );

    try {
      await ref.read(forgotPasswordUseCaseProvider)(email: email);

      state = state.copyWith(isLoading: false, resetPasswordEmailSent: true);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Impossibile inviare l\'email di recupero.',
      );
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    await ref.read(logoutUseCaseProvider)();

    state = const AuthState();
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) {
    return AuthController(ref);
  },
);