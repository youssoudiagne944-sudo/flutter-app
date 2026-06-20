import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/api/affyliate_api_endpoints.dart';
import 'workspace_bottom_bar.dart';

class PaymentsFeatureView extends StatefulWidget {
  final WorkspaceMode mode;
  final WorkspaceNavItem feature;

  const PaymentsFeatureView({
    super.key,
    required this.mode,
    required this.feature,
  });

  @override
  State<PaymentsFeatureView> createState() => _PaymentsFeatureViewState();
}

class _PaymentsFeatureViewState extends State<PaymentsFeatureView> {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  late Future<_PaymentSummary> _future;
  bool _isCreatingStripeSession = false;

  bool get _isReceiver => widget.mode == WorkspaceMode.receiver;

  @override
  void initState() {
    super.initState();
    _future = _fetchSummary();
  }

  Future<_PaymentSummary> _fetchSummary() async {
    try {
      final response = await _dio.get(
        AffyliateApiEndpoints.paymentSummary,
        queryParameters: {
          'mode': widget.mode.slug,
          'include': 'commissions,revenue,collaborations,stripe',
        },
      );

      final raw = response.data;

      if (raw is Map<String, dynamic>) {
        return _PaymentSummary.fromJson(raw);
      }

      return const _PaymentSummary.empty();
    } catch (e) {
      debugPrint('[PAYMENTS-BACKEND-FAKE] Backend non disponibile: $e');
      return const _PaymentSummary.empty();
    }
  }

  void _refresh() {
    setState(() {
      _future = _fetchSummary();
    });
  }

  Future<void> _createStripeCheckout(_PaymentSummary summary) async {
    setState(() {
      _isCreatingStripeSession = true;
    });

    final payload = {
      'mode': widget.mode.slug,
      'currency': summary.currencyCode,
      'amountDue': summary.amountDue,
      'source': 'affyliate_mobile',
      'paymentReason': 'confirmed_customer_commissions',
      'successUrl': 'affyliate://payments/success',
      'cancelUrl': 'affyliate://payments/cancel',
    };

    try {
      final response = await _dio.post(
        AffyliateApiEndpoints.stripeCheckoutSession,
        data: payload,
      );

      final data = response.data;

      if (!mounted) return;

      final checkoutUrl = data is Map ? data['checkoutUrl'] : null;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            checkoutUrl == null
                ? 'Sessione Stripe creata dal backend.'
                : 'Checkout Stripe pronto: $checkoutUrl',
          ),
        ),
      );
    } catch (e) {
      debugPrint('[STRIPE-CHECKOUT-FAKE] Backend Stripe non disponibile: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Backend non disponibile: checkout Stripe già predisposto.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isCreatingStripeSession = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = !_isReceiver;

    return FutureBuilder<_PaymentSummary>(
      future: _future,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final summary = snapshot.data ?? const _PaymentSummary.empty();

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 150),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PaymentsHero(
                isReceiver: _isReceiver,
                loading: loading,
                summary: summary,
              ),
              const SizedBox(height: 16),
              _ProtectedStripeCard(
                isReceiver: _isReceiver,
                summary: summary,
                loading: loading,
                isCreatingStripeSession: _isCreatingStripeSession,
                onPay: summary.amountDue <= 0
                    ? null
                    : () => _createStripeCheckout(summary),
                onRefresh: _refresh,
              ),
              const SizedBox(height: 18),
              _PaymentStatsGrid(
                isReceiver: _isReceiver,
                summary: summary,
                loading: loading,
              ),
              const SizedBox(height: 18),
              _SectionTitle(
                dark: dark,
                title: 'Perché conviene pagare',
                subtitle:
                    'Le commissioni sono collegate a clienti già confermati dal QR.',
              ),
              const SizedBox(height: 12),
              _ValueReminderCard(isReceiver: _isReceiver, summary: summary),
              const SizedBox(height: 18),
              _SectionTitle(
                dark: dark,
                title: 'Movimenti commissioni',
                subtitle:
                    'Ogni riga nasce da un cliente confermato da scansione Receiver.',
              ),
              const SizedBox(height: 12),
              if (summary.movements.isEmpty)
                _EmptyMovementsCard(isReceiver: _isReceiver)
              else
                Column(
                  children: summary.movements
                      .map(
                        (movement) => _MovementCard(
                          isReceiver: _isReceiver,
                          movement: movement,
                          currencySymbol: summary.currencySymbol,
                        ),
                      )
                      .toList(),
                ),
              const SizedBox(height: 14),
              _RiskNoticeCard(isReceiver: _isReceiver),
            ],
          ),
        );
      },
    );
  }
}

class _PaymentSummary {
  final double amountDue;
  final double revenueGenerated;
  final double netGain;
  final int confirmedCustomers;
  final int activeCollaborations;
  final String currencySymbol;
  final String currencyCode;
  final String status;
  final List<_PaymentMovement> movements;

  const _PaymentSummary({
    required this.amountDue,
    required this.revenueGenerated,
    required this.netGain,
    required this.confirmedCustomers,
    required this.activeCollaborations,
    required this.currencySymbol,
    required this.currencyCode,
    required this.status,
    required this.movements,
  });

  const _PaymentSummary.empty()
    : amountDue = 0,
      revenueGenerated = 0,
      netGain = 0,
      confirmedCustomers = 0,
      activeCollaborations = 0,
      currencySymbol = '€',
      currencyCode = 'EUR',
      status = 'waiting_backend',
      movements = const [];

  factory _PaymentSummary.fromJson(Map<String, dynamic> json) {
    final movementsRaw = json['movements'];

    return _PaymentSummary(
      amountDue: _toDouble(json['amountDue']),
      revenueGenerated: _toDouble(json['revenueGenerated']),
      netGain: _toDouble(json['netGain']),
      confirmedCustomers: _toInt(json['confirmedCustomers']),
      activeCollaborations: _toInt(json['activeCollaborations']),
      currencySymbol: '${json['currencySymbol'] ?? '€'}',
      currencyCode: '${json['currencyCode'] ?? 'EUR'}',
      status: '${json['status'] ?? 'pending'}',
      movements: movementsRaw is List
          ? movementsRaw
                .whereType<Map>()
                .map(
                  (item) => _PaymentMovement.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
    );
  }

  double get roi {
    if (amountDue <= 0) return 0;
    return revenueGenerated / amountDue;
  }

  String money(double value) {
    return '$currencySymbol${value.toStringAsFixed(0)}';
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }
}

class _PaymentMovement {
  final String senderName;
  final String offerTitle;
  final int confirmedCustomers;
  final double commissionDue;
  final double generatedRevenue;
  final String status;

  const _PaymentMovement({
    required this.senderName,
    required this.offerTitle,
    required this.confirmedCustomers,
    required this.commissionDue,
    required this.generatedRevenue,
    required this.status,
  });

  factory _PaymentMovement.fromJson(Map<String, dynamic> json) {
    return _PaymentMovement(
      senderName: '${json['senderName'] ?? 'Sender'}',
      offerTitle: '${json['offerTitle'] ?? 'Collaborazione'}',
      confirmedCustomers: _PaymentSummary._toInt(json['confirmedCustomers']),
      commissionDue: _PaymentSummary._toDouble(json['commissionDue']),
      generatedRevenue: _PaymentSummary._toDouble(json['generatedRevenue']),
      status: '${json['status'] ?? 'pending'}',
    );
  }
}

class _PaymentsHero extends StatelessWidget {
  final bool isReceiver;
  final bool loading;
  final _PaymentSummary summary;

  const _PaymentsHero({
    required this.isReceiver,
    required this.loading,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final title = isReceiver ? 'Commissioni protette' : 'Incassi e compensi';

    final body = isReceiver
        ? 'Paghi solo clienti confermati. Ogni euro nasce da una conversione reale.'
        : 'Monitora cosa hai maturato dalle collaborazioni attive.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: isReceiver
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
            Icons.shield_rounded,
            color: isReceiver ? Colors.white : const Color(0xFF263049),
            size: 44,
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: TextStyle(
              color: isReceiver ? Colors.white : const Color(0xFF263049),
              fontSize: 29,
              height: 1.04,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: TextStyle(
              color: isReceiver
                  ? Colors.white.withValues(alpha: 0.95)
                  : const Color(0xFF263049),
              fontSize: 15,
              height: 1.35,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HeroMiniValue(
                    label: 'Da pagare',
                    value: loading ? '...' : summary.money(summary.amountDue),
                    isReceiver: isReceiver,
                    small: true,
                  ),
                ),
                Container(
                  width: 1,
                  height: 42,
                  color: Colors.white.withValues(alpha: 0.22),
                ),
                Expanded(
                  child: _HeroMiniValue(
                    label: 'Valore generato',
                    value: loading
                        ? '...'
                        : summary.money(summary.revenueGenerated),
                    isReceiver: isReceiver,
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

class _HeroMiniValue extends StatelessWidget {
  final String label;
  final String value;
  final bool isReceiver;
  final bool small;

  const _HeroMiniValue({
    required this.label,
    required this.value,
    required this.isReceiver,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: small
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isReceiver
                ? Colors.white.withValues(alpha: 0.82)
                : const Color(0xFF263049),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: isReceiver ? Colors.white : const Color(0xFF263049),
            fontSize: small ? 19 : 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
      ],
    );
  }
}

class _ProtectedStripeCard extends StatelessWidget {
  final bool isReceiver;
  final _PaymentSummary summary;
  final bool loading;
  final bool isCreatingStripeSession;
  final VoidCallback? onPay;
  final VoidCallback onRefresh;

  const _ProtectedStripeCard({
    required this.isReceiver,
    required this.summary,
    required this.loading,
    required this.isCreatingStripeSession,
    required this.onPay,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.96)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9EA9FF).withValues(alpha: 0.12),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(21),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8EA2FF), Color(0xFF8DEAF2)],
                  ),
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loading
                          ? 'Calcolo commissioni...'
                          : summary.amountDue <= 0
                          ? 'Nessun pagamento dovuto'
                          : 'Pagamento commissioni',
                      style: TextStyle(
                        color: text,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Stripe gestisce il pagamento. Affyliate non conserva dati carta.',
                      style: TextStyle(
                        color: sub,
                        height: 1.32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRefresh,
                icon: Icon(Icons.refresh_rounded, color: sub),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              onPressed: isCreatingStripeSession ? null : onPay,
              icon: Icon(
                isCreatingStripeSession
                    ? Icons.hourglass_top_rounded
                    : Icons.credit_card_rounded,
              ),
              label: Text(
                isCreatingStripeSession
                    ? 'Creo checkout Stripe...'
                    : summary.amountDue <= 0
                    ? 'Tutto in regola'
                    : 'Paga ${summary.money(summary.amountDue)} con Stripe',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentStatsGrid extends StatelessWidget {
  final bool isReceiver;
  final _PaymentSummary summary;
  final bool loading;

  const _PaymentStatsGrid({
    required this.isReceiver,
    required this.summary,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _PaymentStatTile(
            isReceiver: isReceiver,
            icon: Icons.qr_code_scanner_rounded,
            label: 'Clienti QR',
            value: loading ? '...' : '${summary.confirmedCustomers}',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PaymentStatTile(
            isReceiver: isReceiver,
            icon: Icons.handshake_rounded,
            label: 'Collab',
            value: loading ? '...' : '${summary.activeCollaborations}',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PaymentStatTile(
            isReceiver: isReceiver,
            icon: Icons.trending_up_rounded,
            label: 'Rapporto',
            value: loading
                ? '...'
                : summary.roi <= 0
                ? '0x'
                : '${summary.roi.toStringAsFixed(1)}x',
          ),
        ),
      ],
    );
  }
}

class _PaymentStatTile extends StatelessWidget {
  final bool isReceiver;
  final IconData icon;
  final String label;
  final String value;

  const _PaymentStatTile({
    required this.isReceiver,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      height: 104,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.94)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: sub, size: 19),
          const SizedBox(height: 7),
          Text(
            value,
            style: TextStyle(
              color: text,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: sub,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueReminderCard extends StatelessWidget {
  final bool isReceiver;
  final _PaymentSummary summary;

  const _ValueReminderCard({required this.isReceiver, required this.summary});

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    final hasValue = summary.revenueGenerated > summary.amountDue;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: hasValue ? const Color(0xFFEAFBF3) : const Color(0xFFFFF7E8),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Icon(
            hasValue ? Icons.savings_rounded : Icons.warning_amber_rounded,
            color: hasValue ? const Color(0xFF1E8A57) : const Color(0xFFB26A00),
            size: 34,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasValue
                      ? 'Stai pagando valore già generato'
                      : 'In attesa di valore confermato',
                  style: TextStyle(
                    color: text,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  hasValue
                      ? 'Le commissioni sono una quota del fatturato portato dalle collaborazioni. Pagare mantiene attivi Sender, offerte e flussi.'
                      : 'Quando arriveranno clienti confermati dal QR, qui vedrai il valore generato rispetto alle commissioni.',
                  style: TextStyle(
                    color: sub,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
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

class _MovementCard extends StatelessWidget {
  final bool isReceiver;
  final _PaymentMovement movement;
  final String currencySymbol;

  const _MovementCard({
    required this.isReceiver,
    required this.movement,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.96)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9FF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.person_pin_circle_rounded),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movement.senderName,
                  style: TextStyle(
                    color: text,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${movement.confirmedCustomers} clienti confermati · ${movement.offerTitle}',
                  style: TextStyle(color: sub, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Text(
            '$currencySymbol${movement.commissionDue.toStringAsFixed(0)}',
            style: TextStyle(color: text, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _EmptyMovementsCard extends StatelessWidget {
  final bool isReceiver;

  const _EmptyMovementsCard({required this.isReceiver});

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.96)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_long_rounded, size: 42, color: sub),
          const SizedBox(height: 12),
          Text(
            'Nessun movimento da pagare',
            style: TextStyle(
              color: text,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Quando un cliente sarà confermato dal QR, il backend invierà qui commissioni, valore generato e stato Stripe.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: sub,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RiskNoticeCard extends StatelessWidget {
  final bool isReceiver;

  const _RiskNoticeCard({required this.isReceiver});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E8),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Color(0xFFB26A00)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Se le commissioni confermate non vengono saldate, le collaborazioni collegate possono essere sospese dal backend.',
              style: TextStyle(
                color: Color(0xFF6F4B11),
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final bool dark;
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.dark,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: dark ? const Color(0xFFFAFFE9) : const Color(0xFF263049),
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: dark ? const Color(0xFFD0D8EA) : const Color(0xFF78839C),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
