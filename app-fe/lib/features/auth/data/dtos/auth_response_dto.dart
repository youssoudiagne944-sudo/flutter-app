import '../../domain/entities/auth_session.dart';
import 'user_dto.dart';

/// DTO della risposta di autenticazione.
/// Formato atteso:
/// {
///   "user": {...},
///   "accessToken": "...",
///   "refreshToken": "..."
/// }
class AuthResponseDto {
  final UserDto user;
  final String accessToken;
  final String refreshToken;

  const AuthResponseDto({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  factory AuthResponseDto.fromJson(Map<String, dynamic> json) {
    return AuthResponseDto(
      user: UserDto.fromJson(json['user'] as Map<String, dynamic>),
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
    );
  }

  AuthSession toEntity() {
    return AuthSession(
      user: user.toEntity(),
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }
}
