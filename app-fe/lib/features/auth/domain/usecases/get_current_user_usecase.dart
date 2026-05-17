import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

/// Usecase per recuperare l'utente attualmente autenticato.
class GetCurrentUserUseCase {
  final AuthRepository repository;

  GetCurrentUserUseCase(this.repository);

  Future<AppUser?> call() {
    return repository.getCurrentUser();
  }
}
