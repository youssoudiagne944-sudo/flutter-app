import '../../domain/entities/app_user.dart';

/// DTO per la richiesta di registrazione.
/// Da adattare quando il backend definirà i campi ufficiali.
class RegisterRequestDto {
  final String fullName;
  final String email;
  final String password;
  final String phone;
  final UserRole role;

  const RegisterRequestDto({
    required this.fullName,
    required this.email,
    required this.password,
    required this.phone,
    required this.role,
  });

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName.trim(),
      'email': email.trim(),
      'password': password,
      'phone': phone.trim(),
      'role': role.name,
    };
  }
}
