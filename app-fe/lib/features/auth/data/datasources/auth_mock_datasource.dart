import '../dtos/auth_response_dto.dart';
import '../dtos/login_request_dto.dart';
import '../dtos/register_request_dto.dart';
import '../dtos/user_dto.dart';
import 'auth_remote_datasource.dart';

/// Datasource mock.
/// Serve per sviluppare il frontend anche se il backend non è ancora pronto.
class AuthMockDataSource implements AuthRemoteDataSource {
  @override
  Future<AuthResponseDto> login(LoginRequestDto dto) async {
    await Future.delayed(const Duration(seconds: 1));

    return AuthResponseDto.fromJson({
      'accessToken': 'fake_access_token',
      'refreshToken': 'fake_refresh_token',
      'user': {
        'id': '1',
        'fullName': 'Mario Rossi',
        'email': dto.email,
        'phone': '+393331234567',
        'role': 'owner',
        'isEmailVerified': true,
      },
    });
  }

  @override
  Future<AuthResponseDto> register(RegisterRequestDto dto) async {
    await Future.delayed(const Duration(seconds: 1));

    return AuthResponseDto.fromJson({
      'accessToken': 'fake_access_token',
      'refreshToken': 'fake_refresh_token',
      'user': {
        'id': '1',
        'fullName': dto.fullName,
        'email': dto.email,
        'phone': dto.phone,
        'role': dto.role.name,
        'isEmailVerified': false,
      },
    });
  }

  @override
  Future<void> forgotPassword(String email) async {
    await Future.delayed(const Duration(seconds: 1));
  }

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));

    if (code.trim().length < 4) {
      throw Exception('Codice non valido o scaduto.');
    }

    if (newPassword.trim().length < 8) {
      throw Exception('La nuova password non è valida.');
    }
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  @override
  Future<UserDto> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 500));

    return UserDto.fromJson({
      'id': '1',
      'fullName': 'Mario Rossi',
      'email': 'mario@email.com',
      'phone': '+393331234567',
      'role': 'owner',
      'isEmailVerified': true,
    });
  }

  @override
  Future<AuthResponseDto> verifyEmailOtp({required String code}) async {
    await Future.delayed(const Duration(seconds: 1));

    // Il mock simula sempre verifica riuscita
    return AuthResponseDto.fromJson({
      'accessToken': 'fake_access_token',
      'refreshToken': 'fake_refresh_token',
      'user': {
        'id': '1',
        'fullName': 'Mario Rossi',
        'email': 'mario@email.com',
        'phone': '+393331234567',
        'role': 'owner',
        'isEmailVerified': true, // ← ora true, verifica completata
      },
    });
  }
}
