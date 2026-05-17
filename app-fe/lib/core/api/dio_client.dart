import 'package:dio/dio.dart';

import '../storage/secure_storage.dart';

/// Client HTTP centrale dell'app.
/// Tutte le chiamate API passano da qui.
/// La UI non deve mai usare Dio direttamente.
class DioClient {
  static Dio create({required SecureStorage secureStorage}) {
    final dio = Dio(
      BaseOptions(
        // TODO: sostituire con l'URL reale del backend.
        // In produzione sarà qualcosa tipo:
        // https://api.affyliate.com/api/v1
        baseUrl: 'https://api.affyliate.com/api/v1',

        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),

        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Prima di ogni richiesta proviamo a leggere l'access token.
          final accessToken = await secureStorage.getAccessToken();

          // Se esiste, lo aggiungiamo nell'header Authorization.
          if (accessToken != null && accessToken.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $accessToken';
          }

          return handler.next(options);
        },
        onError: (error, handler) async {
          // Qui in futuro si può gestire il refresh token automatico.
          // Esempio:
          // - se backend risponde 401
          // - chiamo /auth/refresh
          // - salvo nuovo access token
          // - ripeto la richiesta originale

          return handler.next(error);
        },
      ),
    );

    return dio;
  }
}
