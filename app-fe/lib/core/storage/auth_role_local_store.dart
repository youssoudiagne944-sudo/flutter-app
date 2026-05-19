import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storage locale provvisorio del ruolo selezionato in registrazione.
///
/// Serve durante lo sviluppo finché il backend non restituisce
/// il profilo reale dell'utente con ruolo associato.
/// La chiave è basata sull'email per evitare collisioni tra account.
class AuthRoleLocalStore {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  String _keyForEmail(String email) {
    final normalizedEmail = email.trim().toLowerCase();
    return 'affyliate.auth.role.$normalizedEmail';
  }

  Future<void> saveRole({
    required String email,
    required String roleSlug,
  }) async {
    await _storage.write(
      key: _keyForEmail(email),
      value: roleSlug.trim().toLowerCase(),
    );
  }

  Future<String?> readRole({required String email}) async {
    return _storage.read(key: _keyForEmail(email));
  }

  Future<void> clearRole({required String email}) async {
    await _storage.delete(key: _keyForEmail(email));
  }
}
