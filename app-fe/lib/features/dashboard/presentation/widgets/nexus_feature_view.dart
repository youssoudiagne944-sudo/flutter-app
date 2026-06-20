import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/api/affyliate_api_endpoints.dart';
import 'workspace_bottom_bar.dart';

class NexusFeatureView extends StatefulWidget {
  final WorkspaceMode mode;
  final WorkspaceNavItem feature;

  const NexusFeatureView({
    super.key,
    required this.mode,
    required this.feature,
  });

  @override
  State<NexusFeatureView> createState() => _NexusFeatureViewState();
}

class _NexusFeatureViewState extends State<NexusFeatureView> {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  bool _loading = false;
  String _answer =
      'Nexus è pronto: appena il backend ARIA sarà collegato, leggerà offerte, partnership, scansioni e pagamenti per suggerirti cosa fare.';

  bool get _isReceiver => widget.mode == WorkspaceMode.receiver;

  Future<void> _askNexus() async {
    setState(() {
      _loading = true;
      _answer = 'Nexus sta analizzando la tua attività...';
    });

    try {
      final response = await _dio.post(
        AffyliateApiEndpoints.nexusAdvisor,
        data: {
          'mode': widget.mode.slug,
          'source': 'affyliate_mobile',
          'context': [
            'partnerships',
            'offers',
            'bookings',
            'payments',
            'qr_scans',
          ],
        },
      );

      final data = response.data;

      if (!mounted) return;

      setState(() {
        _answer = data is Map && data['message'] != null
            ? '${data['message']}'
            : 'Nexus ha completato l’analisi.';
      });
    } catch (e) {
      debugPrint('[NEXUS-ARIA-FAKE] Backend non disponibile: $e');

      if (!mounted) return;

      setState(() {
        _answer = _isReceiver
            ? 'Suggerimento Nexus: pubblica una proposta chiara per i Sender, poi usa le scansioni QR per confermare clienti reali e mantenere puliti i pagamenti.'
            : 'Suggerimento Nexus: punta sulle attività con offerta più semplice da spiegare, manda clienti tracciati e monitora le commissioni in tempo reale.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = !_isReceiver;
    final text = dark ? const Color(0xFFFAFFE9) : const Color(0xFF263049);
    final sub = dark ? const Color(0xFFD0D8EA) : const Color(0xFF78839C);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 150),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(36),
              gradient: _isReceiver
                  ? const LinearGradient(
                      colors: [Color(0xFF8EA2FF), Color(0xFF8DEAF2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : const LinearGradient(
                      colors: [
                        Color(0xFF252D40),
                        Color(0xFF2F3850),
                        Color(0xFFD8FF8F),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: _isReceiver ? Colors.white : const Color(0xFF263049),
                  size: 46,
                ),
                const SizedBox(height: 18),
                Text(
                  'Nexus',
                  style: TextStyle(
                    color: _isReceiver ? Colors.white : const Color(0xFF263049),
                    fontSize: 36,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isReceiver
                      ? 'L’IA che legge il tuo network e ti dice dove crescere.'
                      : 'L’IA che trova dove mandare clienti e monetizzare meglio.',
                  style: TextStyle(
                    color: _isReceiver
                        ? Colors.white.withValues(alpha: 0.94)
                        : const Color(0xFF263049),
                    fontSize: 15,
                    height: 1.35,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: dark
                  ? const Color(0xFF252D40)
                  : Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(32),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _loading ? 'Analisi in corso' : 'Consiglio operativo',
                  style: TextStyle(
                    color: text,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _answer,
                  style: TextStyle(
                    color: sub,
                    height: 1.38,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _askNexus,
                    icon: Icon(
                      _loading
                          ? Icons.hourglass_top_rounded
                          : Icons.auto_awesome_rounded,
                    ),
                    label: Text(
                      _loading ? 'Nexus sta pensando...' : 'Chiedi a Nexus',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _NexusActionGrid(isReceiver: _isReceiver),
        ],
      ),
    );
  }
}

class _NexusActionGrid extends StatelessWidget {
  final bool isReceiver;

  const _NexusActionGrid({required this.isReceiver});

  @override
  Widget build(BuildContext context) {
    final items = isReceiver
        ? [
            ('Offerte', 'Cosa proporre ai Sender', Icons.local_offer_rounded),
            ('QR', 'Conversioni confermate', Icons.qr_code_scanner_rounded),
            ('Pagamenti', 'Commissioni sostenibili', Icons.payments_rounded),
            ('Partner', 'Chi può portarti clienti', Icons.handshake_rounded),
          ]
        : [
            ('Strutture', 'Dove mandare clienti', Icons.apartment_rounded),
            ('Accordi', 'Proposte più convenienti', Icons.handshake_rounded),
            ('Prenotazioni', 'Clienti inviati', Icons.calendar_month_rounded),
            ('Commissioni', 'Guadagni maturati', Icons.payments_rounded),
          ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.22,
      ),
      itemBuilder: (context, index) {
        final item = items[index];

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(item.$3, color: const Color(0xFF8EA2FF)),
              const Spacer(),
              Text(
                item.$1,
                style: const TextStyle(
                  color: Color(0xFF263049),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.$2,
                style: const TextStyle(
                  color: Color(0xFF78839C),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
