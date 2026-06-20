import 'app_user.dart';

/// Payload applicativo raccolto durante la registrazione business.
/// Clerk gestisce identità/autenticazione.
/// Questo oggetto contiene invece i dati dell'attività da inviare
/// al backend/admin Affyliate dopo la verifica email completata.
///
/// Struttura globale:
/// - campi business universali;
/// - tax ID generico con label dinamica in base al Paese.
class CompanyRegistrationPayload {
  final UserRole selectedRole;

  final String businessName;
  final String businessType;
  final String countryCode;
  final String city;
  final String address;
  final String businessPhone;
  final String businessEmail;
  final String website;
  final String taxId;
  final String taxIdLabel;

  final String fullName;
  final String referentRole;
  final String email;
  final String phone;

  final bool documentVerificationSelected;

  const CompanyRegistrationPayload({
    required this.selectedRole,
    required this.businessName,
    required this.businessType,
    required this.countryCode,
    required this.city,
    required this.address,
    required this.businessPhone,
    required this.businessEmail,
    required this.website,
    required this.taxId,
    required this.taxIdLabel,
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

      // Dati business globali
      'businessName': businessName,
      'businessType': businessType,
      'country': countryCode,
      'city': city,
      'address': address,
      'businessPhone': businessPhone,
      'businessEmail': businessEmail,
      'website': website,

      // Identificativo fiscale adattivo
      'taxId': taxId,
      'taxIdLabel': taxIdLabel,

      // Referente account
      'referentFullName': fullName,
      'referentRole': referentRole,
      'email': email,
      'phone': phone,

      'documentVerificationSelected': documentVerificationSelected,
      'source': 'mobile_registration',
    };
  }
}
