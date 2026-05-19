import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:state_notifier/state_notifier.dart';

import '../../data/datasources/host_datasource.dart';
import '../../domain/host_data.dart';

// ─── PROVIDER DATASOURCE ──────────────────────────────────────────────────────
// Per passare al backend reale sostituisci HostMockDataSource
// con HostRemoteDataSource(dio: ref.watch(dioProvider)).

final hostDataSourceProvider = Provider<HostDataSource>((ref) {
  return HostMockDataSource();
});

// ─── STATO ────────────────────────────────────────────────────────────────────

class HostState {
  final bool isLoading;
  final HostExtendedData? data;
  final String? errorMessage;

  const HostState({
    this.isLoading = false,
    this.data,
    this.errorMessage,
  });

  HostState copyWith({
    bool? isLoading,
    HostExtendedData? data,
    String? errorMessage,
  }) {
    return HostState(
      isLoading: isLoading ?? this.isLoading,
      data: data ?? this.data,
      errorMessage: errorMessage,
    );
  }
}

// ─── CONTROLLER ───────────────────────────────────────────────────────────────

class HostController extends StateNotifier<HostState> {
  final HostDataSource _dataSource;

  HostController(this._dataSource) : super(const HostState()) {
    load();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final data = await _dataSource.getHostData();
      state = state.copyWith(isLoading: false, data: data);
    } catch (e) {
      debugPrint('[HOST-CONTROLLER] errore load: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Impossibile caricare i dati. Riprova.',
      );
    }
  }

  Future<void> addSubordinate({
    required String fullName,
    required String email,
    required SubordinateRole role,
  }) async {
    try {
      final newSub = await _dataSource.addSubordinate(
        fullName: fullName,
        email: email,
        role: role,
      );
      final current = state.data;
      if (current == null) return;
      state = state.copyWith(
        data: HostExtendedData(
          balance: current.balance,
          currentMonthRevenue: current.currentMonthRevenue,
          referredClients: current.referredClients,
          conversionRate: current.conversionRate,
          activePartners: current.activePartners,
          activeQrCodes: current.activeQrCodes,
          totalClients: current.totalClients,
          subordinates: [...current.subordinates, newSub],
          qrCodes: current.qrCodes,
          activities: current.activities,
        ),
      );
    } catch (e) {
      debugPrint('[HOST-CONTROLLER] errore addSubordinate: $e');
      state = state.copyWith(
        errorMessage: 'Impossibile aggiungere il collaboratore.',
      );
    }
  }

  Future<void> removeSubordinate(String id) async {
    try {
      await _dataSource.removeSubordinate(id);
      final current = state.data;
      if (current == null) return;
      state = state.copyWith(
        data: HostExtendedData(
          balance: current.balance,
          currentMonthRevenue: current.currentMonthRevenue,
          referredClients: current.referredClients,
          conversionRate: current.conversionRate,
          activePartners: current.activePartners,
          activeQrCodes: current.activeQrCodes,
          totalClients: current.totalClients,
          subordinates: current.subordinates.where((s) => s.id != id).toList(),
          qrCodes: current.qrCodes,
          activities: current.activities,
        ),
      );
    } catch (e) {
      debugPrint('[HOST-CONTROLLER] errore removeSubordinate: $e');
      state = state.copyWith(
        errorMessage: 'Impossibile rimuovere il collaboratore.',
      );
    }
  }

  Future<void> createQrCode(String label) async {
    try {
      final newQr = await _dataSource.createQrCode(label);
      final current = state.data;
      if (current == null) return;
      state = state.copyWith(
        data: HostExtendedData(
          balance: current.balance,
          currentMonthRevenue: current.currentMonthRevenue,
          referredClients: current.referredClients,
          conversionRate: current.conversionRate,
          activePartners: current.activePartners,
          activeQrCodes: current.activeQrCodes + 1,
          totalClients: current.totalClients,
          subordinates: current.subordinates,
          qrCodes: [...current.qrCodes, newQr],
          activities: current.activities,
        ),
      );
    } catch (e) {
      debugPrint('[HOST-CONTROLLER] errore createQrCode: $e');
      state = state.copyWith(
        errorMessage: 'Impossibile creare il QR code.',
      );
    }
  }

  Future<void> deactivateQrCode(String id) async {
    try {
      await _dataSource.deactivateQrCode(id);
      final current = state.data;
      if (current == null) return;
      state = state.copyWith(
        data: HostExtendedData(
          balance: current.balance,
          currentMonthRevenue: current.currentMonthRevenue,
          referredClients: current.referredClients,
          conversionRate: current.conversionRate,
          activePartners: current.activePartners,
          activeQrCodes: (current.activeQrCodes - 1).clamp(0, 9999),
          totalClients: current.totalClients,
          subordinates: current.subordinates,
          qrCodes: current.qrCodes.map((qr) {
            return qr.id == id
                ? HostQrCode(
                    id: qr.id,
                    label: qr.label,
                    url: qr.url,
                    isActive: false,
                    scanCount: qr.scanCount,
                  )
                : qr;
          }).toList(),
          activities: current.activities,
        ),
      );
    } catch (e) {
      debugPrint('[HOST-CONTROLLER] errore deactivateQrCode: $e');
      state = state.copyWith(
        errorMessage: 'Impossibile disattivare il QR code.',
      );
    }
  }
}

// ─── PROVIDER PRINCIPALE ──────────────────────────────────────────────────────

final hostControllerProvider =
    StateNotifierProvider<HostController, HostState>((ref) {
  return HostController(ref.watch(hostDataSourceProvider));
});