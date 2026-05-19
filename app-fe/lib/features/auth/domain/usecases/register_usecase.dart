import '../entities/app_user.dart';
import '../entities/auth_pending_verification.dart'; // ← import corretto
import '../repositories/auth_repository.dart';

/// Usecase per la registrazione.
/// Restituisce uno stato di verifica pendente, non una sessione attiva.
/// La sessione verrà creata solo dopo verifyEmailOtp.
class RegisterUseCase {
  final AuthRepository repository;

  RegisterUseCase(this.repository);

  Future<AuthPendingVerification> call({
    // ← era Future<AuthSession>
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
  }) {
    return repository.register(
      fullName: fullName,
      email: email,
      password: password,
      phone: phone,
      role: role,
    );
  }
}
