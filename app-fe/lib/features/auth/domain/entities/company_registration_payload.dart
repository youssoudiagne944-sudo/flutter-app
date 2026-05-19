import 'app_user.dart';

/// Payload applicativo raccolto durante la registrazione premium.
/// Clerk gestisce identità/autenticazione.
/// Questo oggetto contiene invece i dati business da inviare
/// al backend/admin Affyliate dopo verifica email completata.
class CompanyRegistrationPayload {
  final UserRole selectedRole;

  final String companyName;
  final String vatNumber;
  final String companyFiscalCode;
  final String pec;
  final String legalAddress;

  final String fullName;
  final String referentRole;
  final String email;
  final String phone;

  final bool documentVerificationSelected;

  const CompanyRegistrationPayload({
    required this.selectedRole,
    required this.companyName,
    required this.vatNumber,
    required this.companyFiscalCode,
    required this.pec,
    required this.legalAddress,
    required this.fullName,
    required this.referentRole,
    required this.email,
    required this.phone,
    required this.documentVerificationSelected,
  });

  String get roleSlug {
    switch (selectedRole) {
      case UserRole.host:
        return 'host';
      case UserRole.ambassador:
        return 'ambassador';
      case UserRole.owner:
        return 'owner';
      case UserRole.client:
        return 'client';
      case UserRole.unknown:
        return 'unknown';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'role': roleSlug,

      'companyName': companyName,
      'vatNumber': vatNumber,
      'companyFiscalCode': companyFiscalCode,
      'pec': pec,
      'legalAddress': legalAddress,

      'referentFullName': fullName,
      'referentRole': referentRole,
      'email': email,
      'phone': phone,

      'documentVerificationSelected': documentVerificationSelected,
      'source': 'mobile_registration',
    };
  }
}
