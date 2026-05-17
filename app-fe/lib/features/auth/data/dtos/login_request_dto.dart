/// DTO per la richiesta di login.
/// Questo oggetto conosce il formato JSON richiesto dal backend.
class LoginRequestDto {
  final String email;
  final String password;

  const LoginRequestDto({required this.email, required this.password});

  Map<String, dynamic> toJson() {
    return {'email': email.trim(), 'password': password};
  }
}
