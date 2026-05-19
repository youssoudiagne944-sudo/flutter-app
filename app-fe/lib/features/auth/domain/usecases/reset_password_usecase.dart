import '../repositories/auth_repository.dart';

/// Use case per completare il reset password tramite codice OTP.
class ResetPasswordUseCase {
  final AuthRepository repository;

  const ResetPasswordUseCase(this.repository);

  Future<void> call({required String code, required String newPassword}) {
    return repository.confirmPasswordReset(
      code: code,
      newPassword: newPassword,
    );
  }
}
