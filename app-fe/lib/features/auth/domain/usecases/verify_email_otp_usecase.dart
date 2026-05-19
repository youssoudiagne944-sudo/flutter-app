import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Completa la registrazione verificando il codice OTP inviato via email.
class VerifyEmailOtpUseCase {
  final AuthRepository repository;

  VerifyEmailOtpUseCase(this.repository);

  Future<AuthSession> call({required String code}) {
    return repository.verifyEmailOtp(code: code);
  }
}
