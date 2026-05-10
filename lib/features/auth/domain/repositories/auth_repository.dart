import '../entities/app_user.dart';
import '../entities/auth_session.dart';

/// Contratto astratto della feature Auth.
/// La presentation e i usecase dipendono da questa interfaccia,
/// non dall'implementazione concreta e non da Dio.
abstract class AuthRepository {
  Future<AuthSession> login({required String email, required String password});

  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
  });

  Future<void> forgotPassword({required String email});

  Future<void> logout();

  Future<AppUser?> getCurrentUser();
}
