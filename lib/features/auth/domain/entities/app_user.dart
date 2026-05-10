/// Ruoli principali previsti da Affyliate.
/// Owner: attività che crea promozioni.
/// Host: attività che porta clienti.
/// Ambassador: persona fisica/referrer.
/// Client: cliente finale, anche se nella V1 probabilmente sarà guest.
enum UserRole { owner, host, ambassador, client, unknown }

/// Entità pura del dominio.
/// Non contiene JSON, Dio, API o dettagli tecnici.
class AppUser {
  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final UserRole role;
  final bool isEmailVerified;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.isEmailVerified,
    this.phone,
  });
}
