import 'package:affyliate/features/auth/domain/entities/auth_pending_verification.dart';

import '../entities/app_user.dart';
import '../entities/auth_session.dart';

/// Contratto astratto della feature Auth.
/// La presentation e i usecase dipendono da questa interfaccia,
/// non dall'implementazione concreta e non da Dio.
abstract class AuthRepository {
  // --- già esistenti ---
  Future<AuthSession> login({required String email, required String password});
  Future<void> forgotPassword({required String email});

  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  });
  Future<void> logout();
  Future<AppUser?> getCurrentUser();

  // --- register ora diventa due step ---
  Future<AuthPendingVerification> register({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
  });

  Future<AuthSession> verifyEmailOtp({required String code});
}
