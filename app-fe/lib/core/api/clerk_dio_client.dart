import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';

/// Interceptor che mantiene il JWT di sessione Clerk tra una chiamata e l'altra.
/// Clerk manda il token nell'header 'authorization' della risposta —
/// va rimandato nelle chiamate successive per mantenere la sessione attiva.
class _ClerkSessionInterceptor extends Interceptor {
  String? _sessionToken;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_sessionToken != null) {
      options.headers['Authorization'] = _sessionToken;
      debugPrint('[CLERK-SESSION] token inviato ✓');
    } else {
      debugPrint('[CLERK-SESSION] nessun token ancora');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final token = response.headers.value('authorization');
    if (token != null && token.isNotEmpty) {
      _sessionToken = token;
      debugPrint('[CLERK-SESSION] token catturato ✓');
    }
    handler.next(response);
  }
}

class ClerkDioClient {
  static Dio create() {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.clerkFrontendApiUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        // Clerk accetta form-encoded per il sign-up
        contentType: 'application/x-www-form-urlencoded',
        headers: {
          'Accept': 'application/json',
          'Clerk-Publishable-Key': AppConstants.clerkPublishableKey,
        },
      ),
    );

    dio.interceptors.add(CookieManager(CookieJar()));
    dio.interceptors.add(_ClerkSessionInterceptor());
    dio.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        logPrint: (o) => debugPrint('[CLERK] $o'),
      ),
    );

    return dio;
  }
}
