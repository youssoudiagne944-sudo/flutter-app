import '../entities/app_user.dart';
import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

/// Usecase per la registrazione.
class RegisterUseCase {
  final AuthRepository repository;

  RegisterUseCase(this.repository);

  Future<AuthSession> call({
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
