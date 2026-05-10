import '../../domain/entities/app_user.dart';

/// DTO dell'utente ricevuto dal backend.
/// Converte il JSON in entità di dominio.
class UserDto {
  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String role;
  final bool isEmailVerified;

  const UserDto({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.isEmailVerified,
    this.phone,
  });

  factory UserDto.fromJson(Map<String, dynamic> json) {
    return UserDto(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      role: json['role'] as String? ?? 'unknown',
      isEmailVerified: json['isEmailVerified'] as bool? ?? false,
    );
  }

  AppUser toEntity() {
    return AppUser(
      id: id,
      fullName: fullName,
      email: email,
      phone: phone,
      role: _mapRole(role),
      isEmailVerified: isEmailVerified,
    );
  }

  UserRole _mapRole(String value) {
    switch (value.toLowerCase()) {
      case 'owner':
        return UserRole.owner;
      case 'host':
        return UserRole.host;
      case 'ambassador':
        return UserRole.ambassador;
      case 'client':
        return UserRole.client;
      default:
        return UserRole.unknown;
    }
  }
}
