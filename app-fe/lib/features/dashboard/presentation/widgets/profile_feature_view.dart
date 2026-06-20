import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/api/affyliate_api_endpoints.dart';
import 'identity/economic_identity_card.dart';
import 'workspace_bottom_bar.dart';

class ProfileFeatureView extends StatefulWidget {
  final WorkspaceMode mode;
  final WorkspaceNavItem feature;

  const ProfileFeatureView({
    super.key,
    required this.mode,
    required this.feature,
  });

  @override
  State<ProfileFeatureView> createState() => _ProfileFeatureViewState();
}

class _ProfileFeatureViewState extends State<ProfileFeatureView> {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  late Future<EconomicIdentity> _future;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _future = _loadIdentity();
  }

  Future<EconomicIdentity> _loadIdentity() async {
    try {
      final response = await _dio.get(
        AffyliateApiEndpoints.economicIdentity,
        queryParameters: {'mode': widget.mode.slug},
      );

      final data = response.data;

      if (data is Map<String, dynamic>) {
        return EconomicIdentity.fromJson(data);
      }

      if (data is Map && data['identity'] is Map) {
        return EconomicIdentity.fromJson(
          Map<String, dynamic>.from(data['identity'] as Map),
        );
      }

      return _mock();
    } catch (e) {
      debugPrint('[ECONOMIC-IDENTITY-API] fallback mock: $e');
      return _mock();
    }
  }

  EconomicIdentity _mock() {
    return widget.mode == WorkspaceMode.receiver
        ? EconomicIdentity.mockReceiver()
        : EconomicIdentity.mockSender();
  }

  Future<void> _createAffy(EconomicIdentity identity) async {
    try {
      await _dio.post(
        AffyliateApiEndpoints.economicIdentityCreateAffy,
        data: {
          'affyId': identity.affyId,
          'mode': widget.mode.slug,
          'source': 'profile_badge',
        },
      );
    } catch (e) {
      debugPrint('[CREATE-AFFY-API] backend non disponibile: $e');
    }
  }

  Future<void> _openHub(EconomicIdentity identity) async {
    try {
      await _dio.get(
        AffyliateApiEndpoints.economicIdentityHub,
        queryParameters: {'affyId': identity.affyId, 'mode': widget.mode.slug},
      );
    } catch (e) {
      debugPrint('[HUB-API] backend non disponibile: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<EconomicIdentity>(
      future: _future,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final identity = snapshot.data ?? _mock();

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 150),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (loading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              EconomicIdentityBadge(
                identity: identity,
                expanded: _expanded,
                onTap: () {
                  setState(() {
                    _expanded = !_expanded;
                  });
                },
                onCreateAffy: () => _createAffy(identity),
                onViewHub: () => _openHub(identity),
              ),
              const SizedBox(height: 16),
              _ExplanationCard(
                title: 'Carta identità economica',
                body:
                    'Questo badge è universale: funziona per multinazionali, pizzerie, studi professionali, creator, enti e cittadini. Nexus userà questi segnali per capire fiducia, settore, ruolo e compatibilità.',
              ),
              const SizedBox(height: 14),
              _FieldsPreview(identity: identity),
            ],
          ),
        );
      },
    );
  }
}

class _ExplanationCard extends StatelessWidget {
  final String title;
  final String body;

  const _ExplanationCard({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8EDF8)),
      ),
      child: Row(
        children: [
          const Icon(Icons.fingerprint_rounded, color: Color(0xFFB99A55)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF202638),
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    color: Color(0xFF5D667D),
                    fontWeight: FontWeight.w700,
                    height: 1.32,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldsPreview extends StatelessWidget {
  final EconomicIdentity identity;

  const _FieldsPreview({required this.identity});

  @override
  Widget build(BuildContext context) {
    final fields = [
      'AffyID',
      'Nome pubblico',
      'Settore',
      'Categoria',
      'Città',
      'Paese',
      'Ruolo',
      'Verifica',
      'AffyRating',
      'Partnership',
      'Clienti mossi',
      'Trust',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8EDF8)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: fields.map<Widget>((field) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F4EA),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFE0D2AA)),
            ),
            child: Text(
              field,
              style: const TextStyle(
                color: Color(0xFF5C4A24),
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
