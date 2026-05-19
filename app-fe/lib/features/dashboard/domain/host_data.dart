import 'package:affyliate/features/dashboard/domain/dashboard_role.dart';

import 'dashboard_data.dart';

// ─── SUBORDINATI ──────────────────────────────────────────────────────────────

enum SubordinateRole {
  receptionist,
  manager,
  porter,
  housekeeper;

  String get label {
    switch (this) {
      case SubordinateRole.receptionist:
        return 'Receptionist';
      case SubordinateRole.manager:
        return 'Manager';
      case SubordinateRole.porter:
        return 'Portiere';
      case SubordinateRole.housekeeper:
        return 'Housekeeping';
    }
  }
}

class HostSubordinate {
  final String id;
  final String fullName;
  final String email;
  final SubordinateRole role;
  final bool isActive;

  const HostSubordinate({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.isActive,
  });

  factory HostSubordinate.fromJson(Map<String, dynamic> json) {
    return HostSubordinate(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      role: SubordinateRole.values.firstWhere(
        (r) => r.name == json['role'],
        orElse: () => SubordinateRole.receptionist,
      ),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'role': role.name,
        'isActive': isActive,
      };
}

// ─── QR CODE ──────────────────────────────────────────────────────────────────

class HostQrCode {
  final String id;
  final String label;
  final String url;
  final bool isActive;
  final int scanCount;

  const HostQrCode({
    required this.id,
    required this.label,
    required this.url,
    required this.isActive,
    required this.scanCount,
  });

  factory HostQrCode.fromJson(Map<String, dynamic> json) {
    return HostQrCode(
      id: json['id'] as String,
      label: json['label'] as String,
      url: json['url'] as String,
      isActive: json['isActive'] as bool? ?? true,
      scanCount: json['scanCount'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'url': url,
        'isActive': isActive,
        'scanCount': scanCount,
      };
}

// ─── DATI COMPLETI HOST ───────────────────────────────────────────────────────
//
// Contiene tutte le metriche dashboard + liste operative.
// Viene popolato interamente dal backend — nessun valore hardcodato.

class HostExtendedData {
  // Metriche finanziarie
  final double balance;
  final double currentMonthRevenue;
  final int referredClients;
  final double conversionRate;

  // Metriche operative
  final int activePartners;
  final int activeQrCodes;
  final int totalClients;

  // Liste
  final List<HostSubordinate> subordinates;
  final List<HostQrCode> qrCodes;
  final List<DashboardActivityData> activities;

  const HostExtendedData({
    required this.balance,
    required this.currentMonthRevenue,
    required this.referredClients,
    required this.conversionRate,
    required this.activePartners,
    required this.activeQrCodes,
    required this.totalClients,
    required this.subordinates,
    required this.qrCodes,
    required this.activities,
  });

  /// Stato vuoto usato mentre il backend non ha ancora risposto.
  /// Nessun numero hardcodato — tutto a zero.
  factory HostExtendedData.empty() {
    return const HostExtendedData(
      balance: 0,
      currentMonthRevenue: 0,
      referredClients: 0,
      conversionRate: 0,
      activePartners: 0,
      activeQrCodes: 0,
      totalClients: 0,
      subordinates: [],
      qrCodes: [],
      activities: [],
    );
  }

  /// Deserializzazione dalla risposta JSON del backend.
  factory HostExtendedData.fromJson(Map<String, dynamic> json) {
    return HostExtendedData(
      balance: (json['balance'] as num?)?.toDouble() ?? 0,
      currentMonthRevenue:
          (json['currentMonthRevenue'] as num?)?.toDouble() ?? 0,
      referredClients: json['referredClients'] as int? ?? 0,
      conversionRate: (json['conversionRate'] as num?)?.toDouble() ?? 0,
      activePartners: json['activePartners'] as int? ?? 0,
      activeQrCodes: json['activeQrCodes'] as int? ?? 0,
      totalClients: json['totalClients'] as int? ?? 0,
      subordinates: (json['subordinates'] as List? ?? [])
          .map((e) => HostSubordinate.fromJson(e as Map<String, dynamic>))
          .toList(),
      qrCodes: (json['qrCodes'] as List? ?? [])
          .map((e) => HostQrCode.fromJson(e as Map<String, dynamic>))
          .toList(),
      activities: (json['activities'] as List? ?? [])
          .map((e) => DashboardActivityData.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Costruisce il DashboardData condiviso dai widget già esistenti
  /// a partire dai dati reali ricevuti dal backend.
  DashboardData toDashboardData() {
    return DashboardData(
      role: DashboardRole.host,
      balance: balance,
      currentMonthRevenue: currentMonthRevenue,
      referredClients: referredClients,
      conversionRate: conversionRate,
      quickActions: const [
        DashboardQuickActionData('Crea QR', 'qr'),
        DashboardQuickActionData('Partner', 'partner'),
        DashboardQuickActionData('Entrate', 'earnings'),
        DashboardQuickActionData('Dettagli', 'details'),
      ],
      stats: [
        DashboardStatData(
          title: 'Partner attivi',
          value: '$activePartners',
          caption: 'Collaborazioni disponibili',
        ),
        DashboardStatData(
          title: 'QR attivi',
          value: '$activeQrCodes',
          caption: 'Codici pronti all\'uso',
        ),
        DashboardStatData(
          title: 'Clienti inviati',
          value: '$totalClients',
          caption: 'Flusso totale generato',
        ),
        DashboardStatData(
          title: 'Tasso conversione',
          value: '${conversionRate.toStringAsFixed(0)}%',
          caption: 'Performance rete locale',
        ),
      ],
      activities: activities,
    );
  }
}