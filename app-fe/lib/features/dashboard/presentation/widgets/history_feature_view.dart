import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/api/affyliate_api_endpoints.dart';
import 'workspace_bottom_bar.dart';

class HistoryFeatureView extends StatefulWidget {
  final WorkspaceMode mode;
  final WorkspaceNavItem feature;

  const HistoryFeatureView({
    super.key,
    required this.mode,
    required this.feature,
  });

  @override
  State<HistoryFeatureView> createState() => _HistoryFeatureViewState();
}

class _HistoryFeatureViewState extends State<HistoryFeatureView> {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );

  late Future<_HistoryResult> _future;
  String _filter = 'all';

  bool get _isReceiver => widget.mode == WorkspaceMode.receiver;

  @override
  void initState() {
    super.initState();
    _future = _fetchHistory();
  }

  Future<_HistoryResult> _fetchHistory() async {
    try {
      final responses = await Future.wait([
        _dio.get(
          AffyliateApiEndpoints.activityTimeline,
          queryParameters: {
            'mode': widget.mode.slug,
            'filter': _filter,
            'limit': 50,
          },
        ),
        _dio.get(
          AffyliateApiEndpoints.activityOffers,
          queryParameters: {'mode': widget.mode.slug, 'limit': 20},
        ),
        _dio.get(
          AffyliateApiEndpoints.activityScans,
          queryParameters: {'mode': widget.mode.slug, 'limit': 20},
        ),
        _dio.get(
          AffyliateApiEndpoints.activityCollaborations,
          queryParameters: {'mode': widget.mode.slug, 'limit': 20},
        ),
        _dio.get(
          AffyliateApiEndpoints.activityPayments,
          queryParameters: {'mode': widget.mode.slug, 'limit': 20},
        ),
      ]);

      final items = <_HistoryItem>[];

      for (final response in responses) {
        final data = response.data;

        if (data is Map && data['items'] is List) {
          items.addAll(
            (data['items'] as List).whereType<Map>().map(
              (item) => _HistoryItem.fromJson(Map<String, dynamic>.from(item)),
            ),
          );
        } else if (data is List) {
          items.addAll(
            data.whereType<Map>().map(
              (item) => _HistoryItem.fromJson(Map<String, dynamic>.from(item)),
            ),
          );
        }
      }

      items.sort((a, b) => b.date.compareTo(a.date));
      return _HistoryResult(items: items);
    } catch (e) {
      debugPrint('[HISTORY-BACKEND-FAKE] Backend storico non disponibile: $e');
      return const _HistoryResult.empty();
    }
  }

  void _refresh() {
    setState(() {
      _future = _fetchHistory();
    });
  }

  void _setFilter(String value) {
    setState(() {
      _filter = value;
      _future = _fetchHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = !_isReceiver;

    return FutureBuilder<_HistoryResult>(
      future: _future,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final result = snapshot.data ?? const _HistoryResult.empty();

        final items = result.items.where((item) {
          if (_filter == 'all') return true;
          return item.type == _filter;
        }).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 150),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatementHero(
                isReceiver: _isReceiver,
                loading: loading,
                total: result.items.length,
                onRefresh: _refresh,
              ),
              const SizedBox(height: 16),
              _InsightCard(
                isReceiver: _isReceiver,
                loading: loading,
                total: result.items.length,
                offers: result.count('offer'),
                scans: result.count('scan'),
                collaborations: result.count('collaboration'),
                payments: result.count('payment'),
              ),
              const SizedBox(height: 16),
              _PremiumFilterBar(
                isReceiver: _isReceiver,
                selected: _filter,
                onSelected: _setFilter,
              ),
              const SizedBox(height: 18),
              _SectionTitle(
                dark: dark,
                title: 'Movimenti',
                subtitle:
                    'Ogni evento importante della tua attività resta tracciato qui.',
              ),
              const SizedBox(height: 12),
              if (loading)
                _BeautifulEmptyCard(
                  isReceiver: _isReceiver,
                  icon: Icons.sync_rounded,
                  title: 'Sincronizzazione in corso',
                  body:
                      'Sto chiedendo al backend offerte, scansioni, accordi e pagamenti.',
                )
              else if (items.isEmpty)
                _BeautifulEmptyCard(
                  isReceiver: _isReceiver,
                  icon: Icons.receipt_long_rounded,
                  title: 'Nessun movimento ancora',
                  body:
                      'Quando pubblichi un’offerta, scannerizzi un QR, accetti una collaborazione o paghi commissioni, lo vedrai qui come in un estratto conto.',
                )
              else
                _StatementList(isReceiver: _isReceiver, items: items),
            ],
          ),
        );
      },
    );
  }
}

class _HistoryResult {
  final List<_HistoryItem> items;

  const _HistoryResult({required this.items});

  const _HistoryResult.empty() : items = const [];

  int count(String type) => items.where((item) => item.type == type).length;
}

class _HistoryItem {
  final String id;
  final String type;
  final String title;
  final String subtitle;
  final String amount;
  final String status;
  final DateTime date;

  const _HistoryItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.status,
    required this.date,
  });

  factory _HistoryItem.fromJson(Map<String, dynamic> json) {
    return _HistoryItem(
      id: '${json['id'] ?? DateTime.now().microsecondsSinceEpoch}',
      type: '${json['type'] ?? 'generic'}',
      title: '${json['title'] ?? json['eventTitle'] ?? 'Movimento'}',
      subtitle:
          '${json['subtitle'] ?? json['description'] ?? 'Evento registrato su Affyliate.'}',
      amount: '${json['amount'] ?? json['value'] ?? ''}',
      status: '${json['status'] ?? 'completed'}',
      date:
          DateTime.tryParse('${json['date'] ?? json['createdAt'] ?? ''}') ??
          DateTime.now(),
    );
  }
}

class _StatementHero extends StatelessWidget {
  final bool isReceiver;
  final bool loading;
  final int total;
  final VoidCallback onRefresh;

  const _StatementHero({
    required this.isReceiver,
    required this.loading,
    required this.total,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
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
          Row(
            children: [
              Container(
                height: 54,
                width: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              const Spacer(),
              IconButton.filledTonal(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Estratto operativo',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              height: 1.02,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.9,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Il diario completo di offerte, QR, accordi, clienti e pagamenti.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.94),
              fontSize: 15,
              height: 1.35,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _HeroPill(text: loading ? 'Sync backend...' : '$total movimenti'),
              const SizedBox(width: 8),
              const _HeroPill(text: 'Audit trail'),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final String text;

  const _HeroPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final bool isReceiver;
  final bool loading;
  final int total;
  final int offers;
  final int scans;
  final int collaborations;
  final int payments;

  const _InsightCard({
    required this.isReceiver,
    required this.loading,
    required this.total,
    required this.offers,
    required this.scans,
    required this.collaborations,
    required this.payments,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.96)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9EA9FF).withValues(alpha: 0.10),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loading ? 'Analisi movimenti...' : 'Panoramica attività',
            style: TextStyle(
              color: text,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            total == 0
                ? 'Appena il backend registra eventi, qui avrai una lettura chiara di tutto quello che succede.'
                : 'Tutto ciò che muove valore dentro Affyliate viene registrato e verificato.',
            style: TextStyle(
              color: sub,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _TinyStat(label: 'Offerte', value: loading ? '...' : '$offers'),
              _TinyStat(label: 'QR', value: loading ? '...' : '$scans'),
              _TinyStat(
                label: 'Collab',
                value: loading ? '...' : '$collaborations',
              ),
              _TinyStat(
                label: 'Pagamenti',
                value: loading ? '...' : '$payments',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TinyStat extends StatelessWidget {
  final String label;
  final String value;

  const _TinyStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 92),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF263049),
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF78839C),
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumFilterBar extends StatelessWidget {
  final bool isReceiver;
  final String selected;
  final ValueChanged<String> onSelected;

  const _PremiumFilterBar({
    required this.isReceiver,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final filters = [
      ('all', 'Tutto'),
      ('offer', 'Offerte'),
      ('scan', 'QR'),
      ('collaboration', 'Accordi'),
      ('payment', 'Pagamenti'),
    ];

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = filters[index];
          final active = selected == item.$1;

          return GestureDetector(
            onTap: () => onSelected(item.$1),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: active
                    ? const LinearGradient(
                        colors: [Color(0xFF8EA2FF), Color(0xFF8DEAF2)],
                      )
                    : null,
                color: active
                    ? null
                    : isReceiver
                    ? Colors.white.withValues(alpha: 0.96)
                    : const Color(0xFF252D40),
              ),
              child: Text(
                item.$2,
                style: TextStyle(
                  color: active ? Colors.white : const Color(0xFF78839C),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatementList extends StatelessWidget {
  final bool isReceiver;
  final List<_HistoryItem> items;

  const _StatementList({required this.isReceiver, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items.map((item) {
        return _MovementStatementCard(isReceiver: isReceiver, item: item);
      }).toList(),
    );
  }
}

class _MovementStatementCard extends StatelessWidget {
  final bool isReceiver;
  final _HistoryItem item;

  const _MovementStatementCard({required this.isReceiver, required this.item});

  IconData get icon {
    return switch (item.type) {
      'offer' => Icons.local_offer_rounded,
      'scan' => Icons.qr_code_scanner_rounded,
      'collaboration' => Icons.handshake_rounded,
      'payment' => Icons.payments_rounded,
      _ => Icons.bolt_rounded,
    };
  }

  Color get accent {
    return switch (item.type) {
      'offer' => const Color(0xFF8EA2FF),
      'scan' => const Color(0xFF12B8C8),
      'collaboration' => const Color(0xFF7B61FF),
      'payment' => const Color(0xFF1E8A57),
      _ => const Color(0xFF78839C),
    };
  }

  String get label {
    return switch (item.type) {
      'offer' => 'Offerta',
      'scan' => 'QR confermato',
      'collaboration' => 'Accordo',
      'payment' => 'Pagamento',
      _ => 'Evento',
    };
  }

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.96)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.title,
                  style: TextStyle(
                    color: text,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: sub,
                    height: 1.28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatDate(item.date),
                style: TextStyle(
                  color: sub,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (item.amount.trim().isNotEmpty) ...[
                const SizedBox(height: 7),
                Text(
                  item.amount,
                  style: TextStyle(color: text, fontWeight: FontWeight.w900),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month';
  }
}

class _BeautifulEmptyCard extends StatelessWidget {
  final bool isReceiver;
  final IconData icon;
  final String title;
  final String body;

  const _BeautifulEmptyCard({
    required this.isReceiver,
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final text = isReceiver ? const Color(0xFF263049) : const Color(0xFFFAFFE9);
    final sub = isReceiver ? const Color(0xFF78839C) : const Color(0xFFD0D8EA);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isReceiver
            ? Colors.white.withValues(alpha: 0.96)
            : const Color(0xFF252D40).withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Container(
            height: 72,
            width: 72,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                colors: [Color(0xFF8EA2FF), Color(0xFF8DEAF2)],
              ),
            ),
            child: Icon(icon, color: Colors.white, size: 34),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: text,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: sub,
              height: 1.38,
              fontWeight: FontWeight.w700,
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
