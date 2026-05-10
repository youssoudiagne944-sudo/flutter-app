import 'app_user.dart';

/// Sessione autenticata dell'utente.
/// Contiene utente + token ricevuti dal backend.
class AuthSession {
  final AppUser user;
  final String accessToken;
  final String refreshToken;

  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });
}
