import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../domain/host_data.dart';

abstract class HostDataSource {
  Future<HostExtendedData> getHostData();
  Future<HostSubordinate> addSubordinate({
    required String fullName,
    required String email,
    required SubordinateRole role,
  });
  Future<void> removeSubordinate(String id);
  Future<HostQrCode> createQrCode(String label);
  Future<void> deactivateQrCode(String id);
}

// ─── MOCK ─────────────────────────────────────────────────────────────────────
// Restituisce dati vuoti — nessun numero hardcodato.
// Usato finché il backend non è pronto.

class HostMockDataSource implements HostDataSource {
  @override
  Future<HostExtendedData> getHostData() async {
    await Future.delayed(const Duration(milliseconds: 600));
    return HostExtendedData.empty();
  }

  @override
  Future<HostSubordinate> addSubordinate({
    required String fullName,
    required String email,
    required SubordinateRole role,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return HostSubordinate(
      id: 'sub_${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName,
      email: email,
      role: role,
      isActive: true,
    );
  }

  @override
  Future<void> removeSubordinate(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    debugPrint('[HOST-MOCK] subordinato rimosso: $id');
  }

  @override
  Future<HostQrCode> createQrCode(String label) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final id = 'qr_${DateTime.now().millisecondsSinceEpoch}';
    return HostQrCode(
      id: id,
      label: label,
      url: 'https://affyliate.app/q/$id',
      isActive: true,
      scanCount: 0,
    );
  }

  @override
  Future<void> deactivateQrCode(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    debugPrint('[HOST-MOCK] QR disattivato: $id');
  }
}

// ─── REMOTE ───────────────────────────────────────────────────────────────────
// Implementazione reale con Dio.
// Per attivarla basta sostituire HostMockDataSource con questa
// nel provider dentro host_controller.dart.

class HostRemoteDataSource implements HostDataSource {
  final Dio dio;

  HostRemoteDataSource({required this.dio});

  @override
  Future<HostExtendedData> getHostData() async {
    final res = await dio.get('/api/host/dashboard');
    return HostExtendedData.fromJson(res.data as Map<String, dynamic>);
  }

  @override
  Future<HostSubordinate> addSubordinate({
    required String fullName,
    required String email,
    required SubordinateRole role,
  }) async {
    final res = await dio.post('/api/host/subordinates', data: {
      'fullName': fullName,
      'email': email,
      'role': role.name,
    });
    return HostSubordinate.fromJson(res.data as Map<String, dynamic>);
  }

  @override
  Future<void> removeSubordinate(String id) async {
    await dio.delete('/api/host/subordinates/$id');
  }

  @override
  Future<HostQrCode> createQrCode(String label) async {
    final res = await dio.post('/api/host/qr-codes', data: {'label': label});
    return HostQrCode.fromJson(res.data as Map<String, dynamic>);
  }

  @override
  Future<void> deactivateQrCode(String id) async {
    await dio.delete('/api/host/qr-codes/$id');
  }
}