import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/api/dio_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/storage/auth_role_local_store.dart';
import '../../data/datasources/auth_clerk_datasource.dart'; // ← nuovo
import '../../data/datasources/auth_mock_datasource.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/datasources/company_registration_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_pending_verification.dart'; // ← nuovo
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/company_registration_payload.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/reset_password_usecase.dart';
import '../../domain/usecases/verify_email_otp_usecase.dart';

// ← era: const bool useMockAuth = true;
enum AuthMode { mock, clerk, remote }

const AuthMode currentAuthMode = AuthMode.mock;

final secureStorageProvider = Provider<SecureStorage>((ref) {
  return SecureStorageImpl();
});

final authRoleLocalStoreProvider = Provider<AuthRoleLocalStore>((ref) {
  return AuthRoleLocalStore();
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

final verifyEmailOtpUseCaseProvider = Provider<VerifyEmailOtpUseCase>((ref) {
  return VerifyEmailOtpUseCase(ref.watch(authRepositoryProvider));
});

final forgotPasswordUseCaseProvider = Provider<ForgotPasswordUseCase>((ref) {
  return ForgotPasswordUseCase(ref.watch(authRepositoryProvider));
});

final resetPasswordUseCaseProvider = Provider<ResetPasswordUseCase>((ref) {
  return ResetPasswordUseCase(ref.watch(authRepositoryProvider));
});

final logoutUseCaseProvider = Provider<LogoutUseCase>((ref) {
  return LogoutUseCase(ref.watch(authRepositoryProvider));
});

final getCurrentUserUseCaseProvider = Provider<GetCurrentUserUseCase>((ref) {
  return GetCurrentUserUseCase(ref.watch(authRepositoryProvider));
});

final companyRegistrationDataSourceProvider =
    Provider<CompanyRegistrationDataSource>((ref) {
      return CompanyRegistrationDataSource();
    });

class AuthState {
  final bool isLoading;
  final AuthSession? session;
  final AuthPendingVerification? pendingVerification;
  final String? pendingRoleSlug; // ← nuovo
  final CompanyRegistrationPayload? pendingCompanyPayload;
  final String? errorMessage;
  final bool resetPasswordEmailSent;

  const AuthState({
    this.isLoading = false,
    this.session,
    this.pendingVerification,
    this.pendingRoleSlug, // ← nuovo
    this.pendingCompanyPayload,
    this.errorMessage,
    this.resetPasswordEmailSent = false,
  });

  AuthState copyWith({
    bool? isLoading,
    AuthSession? session,
    AuthPendingVerification? pendingVerification,
    String? pendingRoleSlug, // ← nuovo
    CompanyRegistrationPayload? pendingCompanyPayload,
    String? errorMessage,
    bool? resetPasswordEmailSent,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      session: session ?? this.session,
      pendingVerification: pendingVerification ?? this.pendingVerification,
      pendingRoleSlug: pendingRoleSlug ?? this.pendingRoleSlug,
      pendingCompanyPayload:
          pendingCompanyPayload ?? this.pendingCompanyPayload,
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

      final storedRoleSlug = await ref
          .read(authRoleLocalStoreProvider)
          .readRole(email: email);

      final resolvedRoleSlug = storedRoleSlug?.trim().isNotEmpty == true
          ? storedRoleSlug!
          : 'owner';

      debugPrint('[AUTH-ROLE] ruolo risolto dopo login: $resolvedRoleSlug');

      state = state.copyWith(
        isLoading: false,
        session: session,
        pendingRoleSlug: resolvedRoleSlug,
      );
    } catch (e, stack) {
      debugPrint('[AUTH-LOGIN-ERROR] $e');
      debugPrint('[AUTH-LOGIN-ERROR] $stack');

      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyLoginError(error: e, email: email),
      );
    }
  }

  String _friendlyLoginError({required Object error, required String email}) {
    final raw = error.toString().toLowerCase();
    final normalizedEmail = email.trim().toLowerCase();
    final pendingEmail = state.pendingVerification?.emailAddress
        .trim()
        .toLowerCase();

    // Caso fortissimo: in questa sessione abbiamo già avviato una registrazione
    // Clerk e stiamo provando a fare login senza aver inserito OTP.
    if (pendingEmail != null && pendingEmail == normalizedEmail) {
      return 'Account non ancora verificato. Completa la verifica email.';
    }

    // Fallback su segnali restituiti da Clerk.
    if (raw.contains('unverified') ||
        raw.contains('not verified') ||
        raw.contains('missing_requirements') ||
        raw.contains('verification required')) {
      return 'Account non ancora verificato. Completa la verifica email.';
    }

    if (raw.contains('password is not a valid parameter')) {
      return 'Login con password non abilitato correttamente su Clerk.';
    }

    if (raw.contains('password')) {
      return 'Email o password non corretti.';
    }

    return 'Accesso non riuscito. Riprova.';
  }

  String _friendlyRegisterError(Object error) {
    final raw = error.toString().toLowerCase();

    if (raw.contains('online data breach') ||
        raw.contains('data breach') ||
        raw.contains('breach')) {
      return 'Questa password risulta compromessa in precedenti violazioni. Scegline una diversa.';
    }

    if (raw.contains('password') &&
        (raw.contains('too weak') ||
            raw.contains('not strong') ||
            raw.contains('invalid'))) {
      return 'La password non rispetta i requisiti di sicurezza.';
    }

    if (raw.contains('already signed in')) {
      return 'Sei già connesso. Esci dall’account prima di crearne uno nuovo.';
    }

    if (raw.contains('form_identifier_exists') ||
        raw.contains('identifier_exists') ||
        raw.contains('already exists') ||
        raw.contains('already registered') ||
        raw.contains('already associated') ||
        raw.contains('already been taken') ||
        raw.contains('identifier') && raw.contains('taken')) {
      return 'Esiste già un account associato a questa email.';
    }

    if (raw.contains('email') && raw.contains('invalid')) {
      return 'L’indirizzo email inserito non è valido.';
    }

    return 'Registrazione non riuscita. Controlla i dati e riprova.';
  }

  String _normalizeRoleSlug(Object? rawRole) {
    final raw = rawRole?.toString().toLowerCase() ?? '';

    if (raw.contains('host')) {
      return 'host';
    }

    if (raw.contains('ambassador')) {
      return 'ambassador';
    }

    return 'owner';
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
    required CompanyRegistrationPayload companyPayload,
  }) async {
    // Clerk non consente un nuovo sign-up mentre esiste già
    // una sessione autenticata attiva.
    if (state.session != null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Sei già connesso. Esci dall’account prima di crearne uno nuovo.',
      );
      return;
    }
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
      final roleSlug = _normalizeRoleSlug(role);

      await ref
          .read(authRoleLocalStoreProvider)
          .saveRole(email: email, roleSlug: roleSlug);

      state = state.copyWith(
        isLoading: false,
        pendingVerification: pending,
        pendingRoleSlug: roleSlug,
        pendingCompanyPayload: companyPayload,
      );
    } catch (e, stack) {
      debugPrint('[AUTH-REGISTER-ERROR] $e');
      debugPrint('[AUTH-REGISTER-ERROR] $stack');

      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyRegisterError(e),
      );
    }
  }

  Future<void> verifyEmailOtp({required String code}) async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      resetPasswordEmailSent: false,
    );

    try {
      final session = await ref.read(verifyEmailOtpUseCaseProvider)(
        code: code.trim(),
      );

      // Registrazione completata: ora esiste una sessione valida.
      // Prima di ripulire lo stato leggiamo ruolo e payload applicativo.
      final roleSlug = state.pendingRoleSlug;
      final companyPayload = state.pendingCompanyPayload;

      // Invio dati business raccolti in registrazione.
      // Se l'endpoint temporaneo non accetta ancora POST,
      // non blocchiamo l'utente: il datasource logga il problema.
      if (companyPayload != null) {
        await ref
            .read(companyRegistrationDataSourceProvider)
            .sendCompanyRegistration(companyPayload);
      }

      // Manteniamo il ruolo selezionato durante la registrazione,
      // così la UI può navigare alla dashboard corretta.
      state = AuthState(session: session, pendingRoleSlug: roleSlug);
    } catch (e, stack) {
      debugPrint('[AUTH-OTP-ERROR] $e');
      debugPrint('[AUTH-OTP-ERROR] $stack');

      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Codice non valido o scaduto. Riprova.',
      );
    }
  }

  String _friendlyForgotPasswordError(Object error) {
    final raw = error.toString().toLowerCase();

    if (raw.contains('not found') ||
        raw.contains('identifier') ||
        raw.contains('account') && raw.contains('not')) {
      return 'Non risulta alcun account associato a questa email.';
    }

    if (raw.contains('network') || raw.contains('connection')) {
      return 'Connessione assente o instabile. Riprova tra qualche istante.';
    }

    return 'Impossibile inviare il codice di recupero. Controlla l’email e riprova.';
  }

  String _friendlyResetPasswordError(Object error) {
    final raw = error.toString().toLowerCase();

    if (raw.contains('code') ||
        raw.contains('expired') ||
        raw.contains('verification')) {
      return 'Codice non valido o scaduto. Richiedine uno nuovo.';
    }

    if (raw.contains('breach') || raw.contains('compromised')) {
      return 'Questa password risulta compromessa. Scegline una diversa.';
    }

    if (raw.contains('password')) {
      return 'La nuova password non rispetta i requisiti di sicurezza.';
    }

    return 'Reset password non riuscito. Riprova.';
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
    } catch (e) {
      debugPrint('[AUTH-FORGOT-PASSWORD-ERROR] $e');

      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyForgotPasswordError(e),
      );
    }
  }

  Future<void> resetPassword({
    required String code,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      await ref.read(resetPasswordUseCaseProvider)(
        code: code,
        newPassword: newPassword,
      );

      state = state.copyWith(isLoading: false, errorMessage: null);
    } catch (e) {
      debugPrint('[AUTH-RESET-PASSWORD-ERROR] $e');

      state = state.copyWith(
        isLoading: false,
        errorMessage: _friendlyResetPasswordError(e),
      );
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      await ref.read(logoutUseCaseProvider)();
      debugPrint('[AUTH-LOGOUT] Logout Clerk completato ✓');
    } catch (e, stack) {
      debugPrint('[AUTH-LOGOUT-ERROR] $e');
      debugPrint('[AUTH-LOGOUT-ERROR] $stack');
    } finally {
      // Anche se il provider remoto dovesse dare un errore,
      // l'app non deve restare visivamente "loggata".
      state = const AuthState();
    }
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) {
    return AuthController(ref);
  },
);
