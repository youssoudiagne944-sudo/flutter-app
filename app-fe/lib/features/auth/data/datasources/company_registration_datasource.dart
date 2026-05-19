import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/company_registration_payload.dart';

/// Data source applicativo separato da Clerk.
/// Clerk autentica; questo invia i dati business raccolti in registrazione.
///
/// Endpoint temporaneo: potrà essere sostituito con quello backend definitivo
/// cambiando solo [companiesEndpoint].
class CompanyRegistrationDataSource {
  static const String companiesEndpoint =
      'https://admin-fe-development.up.railway.app/companies';

  final Dio _dio;

  CompanyRegistrationDataSource({Dio? dio}) : _dio = dio ?? Dio();

  Future<void> sendCompanyRegistration(
    CompanyRegistrationPayload payload,
  ) async {
    try {
      final response = await _dio.post(
        companiesEndpoint,
        data: payload.toJson(),
        options: Options(
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      debugPrint(
        '[COMPANY-REGISTRATION] POST completata: ${response.statusCode}',
      );
    } on DioException catch (e) {
      debugPrint(
        '[COMPANY-REGISTRATION] Invio non riuscito verso endpoint temporaneo.',
      );
      debugPrint('[COMPANY-REGISTRATION] status: ${e.response?.statusCode}');
      debugPrint('[COMPANY-REGISTRATION] body: ${e.response?.data}');
      debugPrint('[COMPANY-REGISTRATION] message: ${e.message}');

      // Non rilancio l'errore:
      // l'autenticazione Clerk deve restare valida anche se
      // l'endpoint admin temporaneo non accetta ancora il payload.
    } catch (e) {
      debugPrint('[COMPANY-REGISTRATION] Errore inatteso: $e');
    }
  }
}
