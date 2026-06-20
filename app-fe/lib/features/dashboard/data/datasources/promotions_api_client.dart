import 'package:dio/dio.dart';

import '../../../../core/api/affyliate_api_endpoints.dart';
import '../../../../core/storage/secure_storage.dart';

class PromotionsApiClient {
  PromotionsApiClient({Dio? dio, SecureStorage? secureStorage})
    : _secureStorage = secureStorage ?? SecureStorageImpl(),
      _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              sendTimeout: const Duration(seconds: 8),
              headers: const {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
            ),
          ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _secureStorage.getAccessToken();
          if (token != null && token.trim().isNotEmpty) {
            final raw = token.startsWith('Bearer ')
                ? token.substring('Bearer '.length).trim()
                : token.trim();
            options.headers['Authorization'] = 'Bearer $raw';
            options.headers['X-Clerk-Token'] = raw;
            options.headers['X-Auth-Token'] = raw;
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;
  final SecureStorage _secureStorage;

  Future<AffyWorkspaceSnapshot> loadWorkspace() async {
    var online = false;
    String? error;

    Future<List<T>> safe<T>(
      Future<List<T>> Function() call,
      List<T> fallback,
    ) async {
      try {
        final result = await call();
        online = true;
        return result;
      } catch (e) {
        error = describePromotionsApiError(e);
        return fallback;
      }
    }

    final data = await Future.wait<List<dynamic>>([
      safe<PromoTemplate>(listOwnTemplates, AffyDemo.ownTemplates),
      safe<PromoTemplate>(listMarketplaceTemplates, AffyDemo.marketplace),
      safe<PromoInstance>(listInstances, AffyDemo.instances),
      safe<PromoOffer>(listOffers, AffyDemo.offers),
      safe<PromoNegotiation>(listNegotiations, AffyDemo.negotiations),
      safe<BookingSupport>(listBookingSupports, AffyDemo.supports),
    ]);

    return AffyWorkspaceSnapshot(
      ownTemplates: data[0].cast<PromoTemplate>(),
      marketplaceTemplates: data[1].cast<PromoTemplate>(),
      instances: data[2].cast<PromoInstance>(),
      offers: data[3].cast<PromoOffer>(),
      negotiations: data[4].cast<PromoNegotiation>(),
      bookingSupports: data[5].cast<BookingSupport>(),
      fromBackend: online,
      errorMessage: online ? null : error,
    );
  }

  Future<List<PromoTemplate>> listOwnTemplates() => _listTemplates('own');

  Future<List<PromoTemplate>> listMarketplaceTemplates() =>
      _listTemplates('marketplace');

  Future<List<PromoTemplate>> _listTemplates(String scope) async {
    final response = await _dio.get<dynamic>(
      AffyliateApiEndpoints.promotionTemplates,
      queryParameters: {'scope': scope, 'limit': 25, 'offset': 0},
    );
    return _items(response.data).map(PromoTemplate.fromMap).toList();
  }

  Future<List<PromoInstance>> listInstances() async {
    final response = await _dio.get<dynamic>(
      AffyliateApiEndpoints.promotionInstances,
      queryParameters: {'role': 'any', 'limit': 25, 'offset': 0},
    );
    return _items(response.data).map(PromoInstance.fromMap).toList();
  }

  Future<List<PromoOffer>> listOffers() async {
    final response = await _dio.get<dynamic>(
      AffyliateApiEndpoints.promotionOffers,
      queryParameters: {'activeOnly': false},
    );
    return _items(response.data).map(PromoOffer.fromMap).toList();
  }

  Future<List<PromoNegotiation>> listNegotiations() async {
    final response = await _dio.get<dynamic>(
      AffyliateApiEndpoints.promotionNegotiations,
      queryParameters: {'role': 'any', 'limit': 25, 'offset': 0},
    );
    return _items(response.data).map(PromoNegotiation.fromMap).toList();
  }

  Future<List<BookingSupport>> listBookingSupports() async {
    final response = await _dio.get<dynamic>(
      AffyliateApiEndpoints.bookingSupports,
      queryParameters: {'limit': 25, 'offset': 0},
    );
    return _items(response.data).map(BookingSupport.fromMap).toList();
  }

  Future<PromoTemplate> createPremiumTemplate({required bool isSender}) async {
    final response = await _dio.post<dynamic>(
      AffyliateApiEndpoints.promotionTemplates,
      data: {
        'title': isSender
            ? 'Nuova promozione sender'
            : 'Nuova promozione receiver',
        'description': isSender
            ? 'Promozione pronta per essere configurata e proposta ai partner.'
            : 'Promozione pronta per essere configurata e pubblicata.',
        'termsAndConditions':
            'Commissione riconosciuta su clienti confermati e valore riscattato.',
        'imageUrl': null,
        'tags': const ['premium', 'travel', 'local-experience'],
        'visibility': 'PUBLIC',
        'discountType': 'PERCENTAGE',
        'discountValue': 10,
        'minOrderValue': null,
        'commissionType': 'PERCENTAGE',
        'commissionValue': isSender ? 15 : 8,
        'redemptionMode': 'MODERATED',
        'validHours': null,
        'maxActivations': null,
        'dailyCap': null,
        'maxActivationsPerUser': null,
        'appliesToAllBranches': true,
        'branchIds': const <String>[],
        'matchType': 'BOOKING',
        'formTemplateVersionId': null,
        'customFields': null,
        'customDefaultLocale': null,
        'customLocalizedContent': null,
      },
    );
    return PromoTemplate.fromMap(_map(response.data));
  }

  Future<PromoTemplate> patchTemplate(PromoTemplate template) async {
    _requireRealId(template.id, 'template');
    final response = await _dio.patch<dynamic>(
      AffyliateApiEndpoints.promotionTemplateById(template.id),
      data: {
        'title': template.title.contains('Premium')
            ? template.title
            : '${template.title} Premium',
        'description':
            template.description ??
            'Promo aggiornata da Affyliate mobile con reward ottimizzato.',
        'commissionType': template.commissionType,
        'commissionValue': template.commissionValue + 1,
        'visibility': template.visibility,
        'tags': {...template.tags, 'featured'}.toList(growable: false),
        'appliesToAllBranches': true,
        'branchIds': const <String>[],
      },
    );
    return PromoTemplate.fromMap(_map(response.data));
  }

  Future<PromoNegotiation> startNegotiation(PromoTemplate template) async {
    _requireRealId(template.id, 'template marketplace');
    final endDate = DateTime.now()
        .add(const Duration(days: 120))
        .toIso8601String()
        .substring(0, 10);
    final response = await _dio.post<dynamic>(
      AffyliateApiEndpoints.promotionNegotiations,
      data: {
        'templateId': template.id,
        'firstRound': {
          'commission': {
            'type': template.commissionType,
            'value': template.commissionValue,
            'currencyCode': template.commissionType == 'FIXED' ? 'EUR' : null,
          },
          'startDate': null,
          'endDate': endDate,
          'notes':
              'Proposta avviata da Affyliate mobile: flusso QR, hub e booking support.',
        },
      },
    );
    return PromoNegotiation.fromMap(_map(response.data));
  }

  Future<PromoOffer> assignOffer({
    required PromoInstance instance,
    required BookingSupport support,
  }) async {
    _requireRealId(instance.id, 'promotion instance');
    _requireRealId(support.id, 'booking support');
    final response = await _dio.post<dynamic>(
      AffyliateApiEndpoints.promotionOffers,
      data: {
        'promotionInstanceId': instance.id,
        'bookingSupportId': support.id,
        'sortOrder': 0,
        'isActive': true,
      },
    );
    return PromoOffer.fromMap(_map(response.data));
  }

  Future<Map<String, dynamic>> resolveQr(String code) async {
    final response = await _dio.get<dynamic>(
      AffyliateApiEndpoints.promotionQrResolve(code),
    );
    return _map(response.data);
  }
}

class AffyWorkspaceSnapshot {
  final List<PromoTemplate> ownTemplates;
  final List<PromoTemplate> marketplaceTemplates;
  final List<PromoInstance> instances;
  final List<PromoOffer> offers;
  final List<PromoNegotiation> negotiations;
  final List<BookingSupport> bookingSupports;
  final bool fromBackend;
  final String? errorMessage;

  const AffyWorkspaceSnapshot({
    required this.ownTemplates,
    required this.marketplaceTemplates,
    required this.instances,
    required this.offers,
    required this.negotiations,
    required this.bookingSupports,
    required this.fromBackend,
    this.errorMessage,
  });

  int get activePromotions =>
      instances.where((item) => item.status == 'ACTIVE').length;
  int get activeOffers => offers.where((item) => item.isActive).length;
  int get qrCount => bookingSupports.length;

  PromoTemplate? get editableTemplate => _firstReal(ownTemplates);
  PromoTemplate? get marketplaceTemplate => _firstReal(marketplaceTemplates);
  PromoInstance? get assignableInstance => _firstReal(instances);
  BookingSupport? get assignableSupport => _firstReal(bookingSupports);
}

class PromoTemplate implements _BackendObject {
  final String id;
  final String title;
  final String? description;
  final String status;
  final String visibility;
  final String commissionType;
  final double commissionValue;
  final String discountType;
  final double discountValue;
  final List<String> tags;

  const PromoTemplate({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.visibility,
    required this.commissionType,
    required this.commissionValue,
    required this.discountType,
    required this.discountValue,
    required this.tags,
  });

  factory PromoTemplate.fromMap(Map<String, dynamic> map) {
    return PromoTemplate(
      id: _string(map, const ['_id', 'id', 'templateId']) ?? 'local-template',
      title: _string(map, const ['title', 'name']) ?? 'Promo senza titolo',
      description: _string(map, const ['description']),
      status: _string(map, const ['status']) ?? 'ACTIVE',
      visibility: _string(map, const ['visibility']) ?? 'PUBLIC',
      commissionType: _string(map, const ['commissionType']) ?? 'PERCENTAGE',
      commissionValue: _number(map, const ['commissionValue']) ?? 0,
      discountType: _string(map, const ['discountType']) ?? 'PERCENTAGE',
      discountValue: _number(map, const ['discountValue']) ?? 0,
      tags: _stringList(map['tags']),
    );
  }

  String get commissionLabel => commissionType == 'FIXED'
      ? 'EUR ${commissionValue.toStringAsFixed(0)}'
      : '${commissionValue.toStringAsFixed(0)}%';

  String get discountLabel => discountType == 'FIXED'
      ? 'EUR ${discountValue.toStringAsFixed(0)}'
      : '${discountValue.toStringAsFixed(0)}%';

  @override
  bool get isFromBackend => _isUuid(id);
}

class PromoInstance implements _BackendObject {
  final String id;
  final String title;
  final String status;
  final String commissionType;
  final double commissionValue;
  final int activationCount;

  const PromoInstance({
    required this.id,
    required this.title,
    required this.status,
    required this.commissionType,
    required this.commissionValue,
    required this.activationCount,
  });

  factory PromoInstance.fromMap(Map<String, dynamic> map) {
    return PromoInstance(
      id:
          _string(map, const ['_id', 'id', 'promotionInstanceId']) ??
          'local-instance',
      title: _string(map, const ['title', 'instanceTitle']) ?? 'Promo attiva',
      status: _string(map, const ['status']) ?? 'ACTIVE',
      commissionType: _string(map, const ['commissionType']) ?? 'PERCENTAGE',
      commissionValue: _number(map, const ['commissionValue']) ?? 0,
      activationCount: (_number(map, const ['activationCount']) ?? 0).round(),
    );
  }

  String get commissionLabel => commissionType == 'FIXED'
      ? 'EUR ${commissionValue.toStringAsFixed(0)}'
      : '${commissionValue.toStringAsFixed(0)}%';

  @override
  bool get isFromBackend => _isUuid(id);
}

class PromoOffer implements _BackendObject {
  final String id;
  final String title;
  final bool isActive;

  const PromoOffer({
    required this.id,
    required this.title,
    required this.isActive,
  });

  factory PromoOffer.fromMap(Map<String, dynamic> map) {
    return PromoOffer(
      id: _string(map, const ['_id', 'id', 'offerId']) ?? 'local-offer',
      title: _string(map, const ['instanceTitle', 'title']) ?? 'Offerta attiva',
      isActive: _bool(map, const ['isActive']) ?? true,
    );
  }

  @override
  bool get isFromBackend => _isUuid(id);
}

class PromoNegotiation implements _BackendObject {
  final String id;
  final String title;
  final String counterpart;
  final String status;
  final double commissionValue;

  const PromoNegotiation({
    required this.id,
    required this.title,
    required this.counterpart,
    required this.status,
    required this.commissionValue,
  });

  factory PromoNegotiation.fromMap(Map<String, dynamic> map) {
    final snapshot = _map(map['templateSnapshot']);
    final rounds = map['rounds'] is List ? map['rounds'] as List<dynamic> : [];
    final lastRound = rounds.isNotEmpty
        ? _map(rounds.last)
        : <String, dynamic>{};
    final host = _map(map['hostOrg']);
    final owner = _map(map['ownerOrg']);
    return PromoNegotiation(
      id:
          _string(map, const ['_id', 'id', 'negotiationId']) ??
          'local-negotiation',
      title: _string(snapshot, const ['title']) ?? 'Accordo Affy',
      counterpart:
          _string(host, const ['tradeName', 'legalName']) ??
          _string(owner, const ['tradeName', 'legalName']) ??
          'Partner',
      status: _string(map, const ['status']) ?? 'OPEN',
      commissionValue:
          _number(lastRound, const ['commissionValue']) ??
          _number(map, const ['commissionValue']) ??
          0,
    );
  }

  String get commissionLabel => '${commissionValue.toStringAsFixed(0)}%';

  @override
  bool get isFromBackend => _isUuid(id);
}

class BookingSupport implements _BackendObject {
  final String id;
  final String type;
  final String label;
  final String scanCode;
  final String? scanUrl;
  final int offersCount;
  final bool isActive;

  const BookingSupport({
    required this.id,
    required this.type,
    required this.label,
    required this.scanCode,
    this.scanUrl,
    required this.offersCount,
    required this.isActive,
  });

  factory BookingSupport.fromMap(Map<String, dynamic> map) {
    return BookingSupport(
      id:
          _string(map, const ['_id', 'id', 'bookingSupportId']) ??
          'local-support',
      type: _string(map, const ['type']) ?? 'QR_CODE',
      label: _string(map, const ['label']) ?? 'QR pubblico',
      scanCode: _string(map, const ['scanCode', 'code']) ?? 'QR-NON-ASSEGNATO',
      scanUrl: _string(map, const ['scanUrl', 'url']),
      offersCount: (_number(map, const ['offersCount']) ?? 0).round(),
      isActive: _bool(map, const ['isActive']) ?? true,
    );
  }

  @override
  bool get isFromBackend => _isUuid(id);
}

String describePromotionsApiError(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    final message = _errorMessage(error.response?.data) ?? error.message;
    if (status != null) {
      return 'Backend $status: ${message ?? 'request failed'}';
    }
    return message ?? 'Backend non raggiungibile';
  }
  return error.toString();
}

abstract interface class _BackendObject {
  bool get isFromBackend;
}

T? _firstReal<T extends _BackendObject>(List<T> items) {
  for (final item in items) {
    if (item.isFromBackend) return item;
  }
  return null;
}

void _requireRealId(String id, String label) {
  if (!_isUuid(id)) {
    throw StateError(
      'Serve un $label reale dal backend prima di questa azione.',
    );
  }
}

List<Map<String, dynamic>> _items(dynamic data) {
  if (data is List) return data.map(_map).toList(growable: false);
  final map = _map(data);
  for (final key in const ['items', 'data', 'results', 'rows']) {
    final value = map[key];
    if (value is List) return value.map(_map).toList(growable: false);
  }
  return map.isEmpty ? const [] : [map];
}

Map<String, dynamic> _map(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return const <String, dynamic>{};
}

String? _string(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value == null) continue;
    final text = value.toString().trim();
    if (text.isNotEmpty) return text;
  }
  return null;
}

double? _number(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value is num) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null) return parsed;
    }
  }
  return null;
}

bool? _bool(Map<String, dynamic> map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value is bool) return value;
    if (value == 'true') return true;
    if (value == 'false') return false;
  }
  return null;
}

List<String> _stringList(dynamic value) {
  if (value is List) {
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
  if (value is String && value.trim().isNotEmpty) {
    return value.split(',').map((item) => item.trim()).toList(growable: false);
  }
  return const [];
}

String? _errorMessage(dynamic data) {
  final map = _map(data);
  final message = map['message'];
  if (message is String) return message;
  if (message is List && message.isNotEmpty) return message.first.toString();
  return null;
}

bool _isUuid(String value) {
  return RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(value);
}

class AffyDemo {
  static const List<PromoTemplate> ownTemplates = [];
  static const List<PromoTemplate> marketplace = [];
  static const List<PromoInstance> instances = [];
  static const List<PromoOffer> offers = [];
  static const List<PromoNegotiation> negotiations = [];
  static const List<BookingSupport> supports = [];
}
