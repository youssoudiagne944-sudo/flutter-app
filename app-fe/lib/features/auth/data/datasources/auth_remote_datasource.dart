import 'package:dio/dio.dart';

import '../dtos/auth_response_dto.dart';
import '../dtos/login_request_dto.dart';
import '../dtos/register_request_dto.dart';
import '../dtos/user_dto.dart';

/// Datasource astratto.
/// Il repository dipende da questa interfaccia, non direttamente da Dio.
abstract class AuthRemoteDataSource {
  Future<AuthResponseDto> login(LoginRequestDto dto);

  Future<AuthResponseDto> register(RegisterRequestDto dto);

  Future<void> forgotPassword(String email);

  /// Completa il reset password dopo l'invio del codice OTP.
  /// In modalità Clerk usa resetPasswordEmailCode.
  /// In modalità backend remoto verrà collegato all'endpoint reale.
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  });

  Future<void> logout();

  Future<UserDto> getCurrentUser();

  Future<AuthResponseDto> verifyEmailOtp({required String code});
}

/// Implementazione reale che usa Dio.
/// Qui stanno gli endpoint REST del backend Node.js.
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio dio;

  AuthRemoteDataSourceImpl({required this.dio});

  @override
  Future<AuthResponseDto> login(LoginRequestDto dto) async {
    final response = await dio.post('/auth/login', data: dto.toJson());

    return AuthResponseDto.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthResponseDto> register(RegisterRequestDto dto) async {
    final response = await dio.post('/auth/register', data: dto.toJson());

    return AuthResponseDto.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> forgotPassword(String email) async {
    await dio.post('/auth/forgot-password', data: {'email': email.trim()});
  }

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    // Endpoint provvisorio: quando il backend sarà pronto
    // basterà allineare il path e il payload richiesto.
    await dio.post(
      '/auth/reset-password',
      data: {'code': code.trim(), 'newPassword': newPassword},
    );
  }

  @override
  Future<void> logout() async {
    await dio.post('/auth/logout');
  }

  @override
  Future<UserDto> getCurrentUser() async {
    final response = await dio.get('/auth/me');

    return UserDto.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<AuthResponseDto> verifyEmailOtp({required String code}) async {
    final response = await dio.post('/auth/verify-email', data: {'code': code});
    return AuthResponseDto.fromJson(response.data as Map<String, dynamic>);
  }
}
