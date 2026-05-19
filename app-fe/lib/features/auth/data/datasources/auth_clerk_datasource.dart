import 'package:clerk_auth/clerk_auth.dart';
import 'package:flutter/foundation.dart';

import '../dtos/auth_response_dto.dart';
import '../dtos/login_request_dto.dart';
import '../dtos/register_request_dto.dart';
import '../dtos/user_dto.dart';
import 'auth_remote_datasource.dart';

class AuthClerkDataSource implements AuthRemoteDataSource {
  Auth? _auth;

  Future<Auth> _ensureInitialized() async {
    if (_auth != null) return _auth!;

    _auth = Auth(
      config: AuthConfig(
        publishableKey:
            'pk_test_aG9wZWZ1bC1tb3JheS00Mi5jbGVyay5hY2NvdW50cy5kZXYk',
        // ignore: invalid_use_of_visible_for_testing_member
        persistor: Persistor.none, // ← niente file system, va bene per ora
      ),
    );

    await _auth!.initialize();
    debugPrint('[CLERK-AUTH] inizializzato ✓');
    return _auth!;
  }

  String _extractToken(Auth auth) {
    return auth.session?.lastActiveToken?.jwt ?? '';
  }

  AuthResponseDto _buildDto({
    required User user,
    required String token,
    required String fallbackEmail,
  }) {
    final email =
        user.emailAddresses?.firstOrNull?.emailAddress ?? fallbackEmail;
    final fullName = '${user.firstName ?? ''} ${user.lastName ?? ''}'.trim();

    return AuthResponseDto.fromJson({
      'accessToken': token,
      'refreshToken': token,
      'user': {
        'id': user.id,
        'fullName': fullName,
        'email': email,
        'phone': user.phoneNumbers?.firstOrNull?.phoneNumber,
        'role': 'owner',
        'isEmailVerified': true,
      },
    });
  }

  // ─── LOGIN ───────────────────────────────────────────────────────────────

  @override
  Future<AuthResponseDto> login(LoginRequestDto dto) async {
    final auth = await _ensureInitialized();

    final email = dto.email.trim();
    final password = dto.password;

    debugPrint('[CLERK-AUTH] LOGIN START → $email');

    // Se Clerk ha ancora uno stato precedente incompleto,
    // lo ripuliamo prima del login reale.
    if (!auth.isSignedIn && (auth.signIn != null || auth.signUp != null)) {
      debugPrint('[CLERK-AUTH] Reset stato Clerk pendente prima del login...');
      await auth.resetClient();
    }

    // STEP 1:
    // Creo il tentativo di sign-in SOLO con l'email.
    // Così Clerk genera il SignIn e passa allo stato needsFactor.
    await auth.attemptSignIn(strategy: Strategy.password, identifier: email);

    debugPrint('[CLERK-AUTH] LOGIN STEP 1 → status: ${auth.signIn?.status}');

    // STEP 2:
    // Ora invio la password sul SignIn già creato.
    await auth.attemptSignIn(strategy: Strategy.password, password: password);

    debugPrint('[CLERK-AUTH] LOGIN STEP 2 → status: ${auth.signIn?.status}');

    final user = auth.user;

    if (user == null) {
      throw Exception(
        'Login Clerk non completato. Stato corrente: ${auth.signIn?.status}',
      );
    }

    debugPrint('[CLERK-AUTH] LOGIN OK ✓ userId: ${user.id}');

    return _buildDto(
      user: user,
      token: _extractToken(auth),
      fallbackEmail: email,
    );
  }

  // ─── REGISTER ────────────────────────────────────────────────────────────

  @override
  Future<AuthResponseDto> register(RegisterRequestDto dto) async {
    final auth = await _ensureInitialized();

    final nameParts = dto.fullName.trim().split(' ');
    final firstName = nameParts.first;
    final lastName = nameParts.length > 1
        ? nameParts.sublist(1).join(' ')
        : null;

    await auth.attemptSignUp(
      strategy: Strategy.password,
      firstName: firstName,
      lastName: lastName,
      emailAddress: dto.email,
      password: dto.password,
      passwordConfirmation: dto.password,
    );
    final signUp = auth.signUp;
    debugPrint('[CLERK-AUTH] signUp status: ${signUp?.status}');
    debugPrint('[CLERK-AUTH] signUp missingFields: ${signUp?.missingFields}');
    debugPrint(
      '[CLERK-AUTH] signUp unverifiedFields: ${signUp?.unverifiedFields}',
    );
    debugPrint('[CLERK-AUTH] signUp verifications: ${signUp?.verifications}');
    debugPrint('[CLERK-AUTH] sign-up avviato, OTP inviato ✓');
    // ← era: signUp?.unverifiedFields?.contains('email_address') == true
    if (signUp?.unverifiedFields.isNotEmpty == true) {
      try {
        debugPrint('[CLERK-AUTH] preparando verifica email...');
        final result = await auth.attemptSignUp(strategy: Strategy.emailCode);
        debugPrint(
          '[CLERK-AUTH] result signUp status: ${result.signUp?.status}',
        );
        debugPrint(
          '[CLERK-AUTH] verifications dopo: ${auth.signUp?.verifications}',
        );
      } catch (e) {
        debugPrint('[CLERK-AUTH] ERRORE prepare: $e');
      }
    }
    return AuthResponseDto.fromJson({
      'accessToken': '',
      'refreshToken': '',
      'user': {
        'id': '',
        'fullName': dto.fullName,
        'email': dto.email,
        'phone': dto.phone,
        'role': dto.role.name,
        'isEmailVerified': false,
      },
    });
  }

  // ─── VERIFY EMAIL OTP ────────────────────────────────────────────────────

  @override
  Future<AuthResponseDto> verifyEmailOtp({required String code}) async {
    final auth = await _ensureInitialized();

    await auth.attemptSignUp(strategy: Strategy.emailCode, code: code);

    final user = auth.user;
    if (user == null) throw Exception('Verifica OTP fallita');

    return _buildDto(user: user, token: _extractToken(auth), fallbackEmail: '');
  }

  // ─── FORGOT PASSWORD ─────────────────────────────────────────────────────

  @override
  Future<void> forgotPassword(String email) async {
    final auth = await _ensureInitialized();

    // Step 1 Clerk:
    // prepara il reset e invia il codice OTP all'email indicata.
    await auth.attemptSignIn(
      strategy: Strategy.resetPasswordEmailCode,
      identifier: email.trim(),
    );
  }

  @override
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    final auth = await _ensureInitialized();

    // Step 2 Clerk:
    // verifica il codice ricevuto e imposta la nuova password.
    await auth.attemptSignIn(
      strategy: Strategy.resetPasswordEmailCode,
      code: code.trim(),
      password: newPassword,
    );
  }

  // ─── LOGOUT ──────────────────────────────────────────────────────────────

  @override
  Future<void> logout() async {
    final auth = _auth;
    if (auth == null) return;
    await auth.signOut();
  }

  // ─── GET CURRENT USER ────────────────────────────────────────────────────

  @override
  Future<UserDto> getCurrentUser() async {
    final auth = await _ensureInitialized();
    final user = auth.user;
    if (user == null) throw Exception('Nessun utente attivo');

    final email = user.emailAddresses?.firstOrNull?.emailAddress ?? '';
    final fullName = '${user.firstName ?? ''} ${user.lastName ?? ''}'.trim();

    return UserDto.fromJson({
      'id': user.id,
      'fullName': fullName,
      'email': email,
      'phone': user.phoneNumbers?.firstOrNull?.phoneNumber,
      'role': 'owner',
      'isEmailVerified': true,
    });
  }
}
