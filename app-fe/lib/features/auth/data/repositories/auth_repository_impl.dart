import '../../../../core/storage/secure_storage.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../dtos/login_request_dto.dart';
import '../dtos/register_request_dto.dart';
import '../../domain/entities/auth_pending_verification.dart';

/// Implementazione concreta del repository Auth.
/// Parla con il datasource e salva i token nello storage sicuro.
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final SecureStorage secureStorage;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.secureStorage,
  });

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final dto = LoginRequestDto(email: email, password: password);

    final result = await remoteDataSource.login(dto);
    final session = result.toEntity();

    await _saveSession(session);

    return session;
  }

  @override
  Future<AuthPendingVerification> register({
    // ← era Future<AuthSession>
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
  }) async {
    final dto = RegisterRequestDto(
      fullName: fullName,
      email: email,
      password: password,
      phone: phone,
      role: role,
    );

    // Chiama il datasource ma NON salva token:
    // l'utente non è ancora verificato, non ha una sessione attiva.
    await remoteDataSource.register(dto);

    return AuthPendingVerification(emailAddress: email);
  }

  @override
  Future<void> forgotPassword({required String email}) {
    return remoteDataSource.forgotPassword(email);
  }

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) {
    return remoteDataSource.confirmPasswordReset(
      code: code,
      newPassword: newPassword,
    );
  }

  @override
  Future<void> logout() async {
    try {
      await remoteDataSource.logout();
    } finally {
      await secureStorage.clearAll();
    }
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    try {
      final userDto = await remoteDataSource.getCurrentUser();
      return userDto.toEntity();
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveSession(AuthSession session) async {
    await secureStorage.saveAccessToken(session.accessToken);
    await secureStorage.saveRefreshToken(session.refreshToken);
  }

  @override
  Future<AuthSession> verifyEmailOtp({required String code}) async {
    final result = await remoteDataSource.verifyEmailOtp(code: code);
    final session = result.toEntity();

    await _saveSession(session);

    return session;
  }
}
