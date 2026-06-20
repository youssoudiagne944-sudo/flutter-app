part of '../dashboard_page.dart';

enum _ActivityFilter { all, pending, confirmed }

// Stati mostrati in UI. Alcuni non hanno ancora eventi mock, ma li teniamo qui
// per non cambiare enum quando arrivano dispute o attese partner reali.
enum _ActivityStatus {
  confirmed,
  pending,
  commissionDue,
  disputed,
  waitingPartner,
}

class _ActivityEvent {
  final String id;
  final String title;
  final String partner;
  final String customer;
  final String amount;
  final String commission;
  final String time;
  final String matchType;
  final String note;
  final _ActivityStatus status;
  final IconData icon;

  const _ActivityEvent({
    required this.id,
    required this.title,
    required this.partner,
    required this.customer,
    required this.amount,
    required this.commission,
    required this.time,
    required this.matchType,
    required this.note,
    required this.status,
    required this.icon,
  });
}

class _ActivityFeaturePage extends StatefulWidget {
  final bool isSender;
  final VoidCallback onOpenScanner;
  final ValueChanged<String> onMessage;

  const _ActivityFeaturePage({
    required this.isSender,
    required this.onOpenScanner,
    required this.onMessage,
  });

  @override
  State<_ActivityFeaturePage> createState() => _ActivityFeaturePageState();
}

class _ActivityFeaturePageState extends State<_ActivityFeaturePage> {
  _ActivityFilter _filter = _ActivityFilter.all;
  bool _showHero = true;
  Timer? _heroTimer;

  @override
  void initState() {
    super.initState();

    _heroTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      setState(() => _showHero = false);
    });
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    super.dispose();
  }

  void _toggleHero() {
    HapticFeedback.selectionClick();
    setState(() => _showHero = !_showHero);
  }

  List<_ActivityEvent> get _events {
    // Mock minimale e intenzionale: uno in attesa e uno validato per ruolo.
    // I numeri restano a zero per non simulare risultati che l'utente non ha.
    if (widget.isSender) {
      return const [
        _ActivityEvent(
          id: 'SND-001',
          title: 'Cliente mandato in attesa',
          partner: 'Partner demo',
          customer: 'Cliente demo',
          amount: '€0,00',
          commission: '€0,00',
          time: 'Ora',
          matchType: 'Sender',
          note:
              'QR scannerizzato, importo non ancora inserito dal Receiver. Resta in attesa finche non viene valorizzato.',
          status: _ActivityStatus.pending,
          icon: Icons.schedule_rounded,
        ),
        _ActivityEvent(
          id: 'SND-002',
          title: 'Cliente mandato validato',
          partner: 'Partner demo',
          customer: 'Cliente demo',
          amount: '€0,00',
          commission: '€0,00',
          time: 'Ora',
          matchType: 'Sender',
          note:
              'QR scannerizzato e importo inserito. L’importo resta modificabile entro 2 ore dalla validazione.',
          status: _ActivityStatus.confirmed,
          icon: Icons.verified_rounded,
        ),
      ];
    }

    return const [
      _ActivityEvent(
        id: 'RCV-001',
        title: 'Cliente in attesa',
        partner: 'Partner demo',
        customer: 'Cliente demo',
        amount: '€0,00',
        commission: '€0,00',
        time: 'Ora',
        matchType: 'Receiver',
        note:
            'QR scannerizzato, importo non ancora inserito. Quando aggiungi l’importo passa tra i validati.',
        status: _ActivityStatus.pending,
        icon: Icons.hourglass_top_rounded,
      ),
      _ActivityEvent(
        id: 'RCV-002',
        title: 'Cliente validato',
        partner: 'Partner demo',
        customer: 'Cliente demo',
        amount: '€0,00',
        commission: '€0,00',
        time: 'Ora',
        matchType: 'Receiver',
        note:
            'QR scannerizzato e importo inserito. Puoi modificare l’importo entro 2 ore.',
        status: _ActivityStatus.confirmed,
        icon: Icons.task_alt_rounded,
      ),
    ];
  }

  List<_ActivityEvent> get _visibleEvents {
    return _events.where((event) {
      switch (_filter) {
        case _ActivityFilter.all:
          return true;
        case _ActivityFilter.pending:
          return event.status == _ActivityStatus.pending ||
              event.status == _ActivityStatus.waitingPartner;
        case _ActivityFilter.confirmed:
          return event.status == _ActivityStatus.confirmed;
      }
    }).toList();
  }

  int get _pendingCount => _events
      .where(
        (e) =>
            e.status == _ActivityStatus.pending ||
            e.status == _ActivityStatus.waitingPartner,
      )
      .length;

  int get _confirmedCount =>
      _events.where((e) => e.status == _ActivityStatus.confirmed).length;

  void _openDetail(_ActivityEvent event) {
    HapticFeedback.mediumImpact();

    // Il dettaglio decide solo la prossima azione visibile; la scansione QR
    // rimane demandata allo shell condiviso.
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.36),
      builder: (context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              0,
              18,
              _sheetBottomInset(context, 18),
            ),
            child: _ActivityDetailSheet(
              event: event,
              isSender: widget.isSender,
              onPrimaryAction: () {
                Navigator.of(context).pop();
                if (event.status == _ActivityStatus.pending ||
                    event.status == _ActivityStatus.waitingPartner) {
                  widget.onMessage(
                    widget.isSender
                        ? 'Richiesta importo inviata a ${event.partner}.'
                        : 'Importo pronto: modificabile entro 2 ore dalla validazione.',
                  );
                } else {
                  widget.onMessage('Azione eseguita su ${event.id}.');
                }
              },
              onSecondaryAction: () {
                Navigator.of(context).pop();
                widget.onMessage('Chat aperta con ${event.partner}.');
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSender = widget.isSender;
    final visible = _visibleEvents;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 108, 22, 138),
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 360),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _showHero
              ? _ActivityHero(
                  key: const ValueKey('activity-big-hero'),
                  isSender: isSender,
                  pending: _pendingCount,
                  confirmed: _confirmedCount,
                  onScanTap: widget.onOpenScanner,
                  onCollapse: _toggleHero,
                )
              : _ActivityCompactHeader(
                  key: const ValueKey('activity-compact-header'),
                  isSender: isSender,
                  pending: _pendingCount,
                  confirmed: _confirmedCount,
                  onExpand: _toggleHero,
                  onScanTap: widget.onOpenScanner,
                ),
        ),
        const SizedBox(height: 12),
        _ActivitySnapshotStrip(
          isSender: isSender,
          confirmed: _confirmedCount,
          pending: _pendingCount,
        ),
        const SizedBox(height: 14),
        _ActivityFilterBar(
          isSender: isSender,
          selected: _filter,
          onChanged: (filter) {
            HapticFeedback.selectionClick();
            setState(() => _filter = filter);
          },
        ),
        const SizedBox(height: 16),
        Text(
          isSender ? 'Clienti mandati' : 'Clienti ricevuti',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 27,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 10),
        if (visible.isEmpty)
          _ActivityEmptyState(
            isSender: isSender,
            onTap: () {
              setState(() => _filter = _ActivityFilter.all);
            },
          )
        else
          for (final event in visible) ...[
            _ActivityEventCard(
              event: event,
              isSender: isSender,
              onTap: () => _openDetail(event),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _ActivityHero extends StatelessWidget {
  final bool isSender;
  final int pending;
  final int confirmed;
  final VoidCallback onScanTap;
  final VoidCallback onCollapse;

  const _ActivityHero({
    super.key,
    required this.isSender,
    required this.pending,
    required this.confirmed,
    required this.onScanTap,
    required this.onCollapse,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFFFFFFFF) : const Color(0xFFE8E5FF);
    final muted = Colors.white.withValues(alpha: 0.70);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isSender
            ? Colors.white.withValues(alpha: 0.14)
            : const Color(0xFF080A15).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: isSender
              ? Colors.white.withValues(alpha: 0.24)
              : const Color(0xFF9188FF).withValues(alpha: 0.38),
        ),
        boxShadow: [
          BoxShadow(
            color: isSender
                ? Colors.black.withValues(alpha: 0.10)
                : const Color(0xFF9188FF).withValues(alpha: 0.16),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ActivityHeroIcon(
                isSender: isSender,
                icon: isSender
                    ? Icons.north_east_rounded
                    : Icons.qr_code_scanner_rounded,
              ),
              const Spacer(),
              _PressableScale(
                onTap: onCollapse,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: const Icon(
                    Icons.keyboard_arrow_up_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (!isSender)
                _PressableScale(
                  onTap: onScanTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8E5FF),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.qr_code_scanner_rounded,
                          color: Color(0xFF080A15),
                          size: 17,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Scansiona',
                          style: TextStyle(
                            color: Color(0xFF080A15),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            isSender ? 'Activity Sender' : 'Activity Receiver',
            style: TextStyle(
              color: accent,
              fontSize: 26,
              height: 0.98,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSender
                ? 'Clienti inviati, conferme partner e commissioni maturate.'
                : 'Clienti ricevuti, QR validati, prenotazioni e commissioni dovute.',
            style: TextStyle(
              color: muted,
              fontSize: 13.5,
              height: 1.25,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityHeroIcon extends StatelessWidget {
  final bool isSender;
  final IconData icon;

  const _ActivityHeroIcon({required this.isSender, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: isSender
            ? Colors.white.withValues(alpha: 0.18)
            : const Color(0xFFE8E5FF).withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: isSender
              ? Colors.white.withValues(alpha: 0.28)
              : const Color(0xFF9188FF).withValues(alpha: 0.34),
        ),
      ),
      child: Icon(
        icon,
        color: isSender ? Colors.white : const Color(0xFFE8E5FF),
        size: 30,
      ),
    );
  }
}

class _ActivityCompactHeader extends StatelessWidget {
  final bool isSender;
  final int pending;
  final int confirmed;
  final VoidCallback onExpand;
  final VoidCallback onScanTap;

  const _ActivityCompactHeader({
    super.key,
    required this.isSender,
    required this.pending,
    required this.confirmed,
    required this.onExpand,
    required this.onScanTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? Colors.white : const Color(0xFFE8E5FF);

    return Container(
      height: 72,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: isSender
            ? Colors.white.withValues(alpha: 0.13)
            : const Color(0xFF080A15).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isSender
              ? Colors.white.withValues(alpha: 0.22)
              : const Color(0xFF9188FF).withValues(alpha: 0.34),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isSender
                  ? Colors.white.withValues(alpha: 0.16)
                  : const Color(0xFFE8E5FF).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(
              isSender
                  ? Icons.north_east_rounded
                  : Icons.qr_code_scanner_rounded,
              color: accent,
              size: 25,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSender ? 'Activity Sender' : 'Activity Receiver',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$confirmed validati · $pending in attesa',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.66),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (!isSender) ...[
            _PressableScale(
              onTap: onScanTap,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8E5FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.qr_code_scanner_rounded,
                  color: Color(0xFF080A15),
                  size: 23,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          _PressableScale(
            onTap: onExpand,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivitySnapshotStrip extends StatelessWidget {
  final bool isSender;
  final int confirmed;
  final int pending;

  const _ActivitySnapshotStrip({
    required this.isSender,
    required this.confirmed,
    required this.pending,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActivityMiniMetric(
            label: 'Validati',
            value: '$confirmed',
            isSender: isSender,
            icon: Icons.verified_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ActivityMiniMetric(
            label: 'In attesa',
            value: '$pending',
            isSender: isSender,
            icon: Icons.hourglass_top_rounded,
          ),
        ),
      ],
    );
  }
}

class _ActivityMiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool isSender;
  final IconData icon;

  const _ActivityMiniMetric({
    required this.label,
    required this.value,
    required this.isSender,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 92,
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: isSender ? const Color(0xFF0875FF) : const Color(0xFF6257F6),
            size: 20,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF667085),
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityFilterBar extends StatelessWidget {
  final bool isSender;
  final _ActivityFilter selected;
  final ValueChanged<_ActivityFilter> onChanged;

  const _ActivityFilterBar({
    required this.isSender,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ActivityFilterPill(
                label: 'Attesa',
                active: selected == _ActivityFilter.pending,
                isSender: isSender,
                onTap: () => onChanged(_ActivityFilter.pending),
              ),
              const SizedBox(width: 8),
              _ActivityFilterPill(
                label: 'Validati',
                active: selected == _ActivityFilter.confirmed,
                isSender: isSender,
                onTap: () => onChanged(_ActivityFilter.confirmed),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: _ActivityFilterPill(
              label: 'Tutto',
              active: selected == _ActivityFilter.all,
              isSender: isSender,
              onTap: () => onChanged(_ActivityFilter.all),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityFilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final bool isSender;
  final VoidCallback onTap;

  const _ActivityFilterPill({
    required this.label,
    required this.active,
    required this.isSender,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? isSender
                    ? Colors.white
                    : const Color(0xFFE8E5FF)
              : Colors.white.withValues(alpha: isSender ? 0.16 : 0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? Colors.white : Colors.white.withValues(alpha: 0.20),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active
                ? const Color(0xFF111827)
                : Colors.white.withValues(alpha: 0.78),
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _ActivityEventCard extends StatelessWidget {
  final _ActivityEvent event;
  final bool isSender;
  final VoidCallback onTap;

  const _ActivityEventCard({
    required this.event,
    required this.isSender,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = _activityStatusStyle(event.status, isSender);

    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FF),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    status.color.withValues(alpha: 0.95),
                    status.color.withValues(alpha: 0.58),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(19),
              ),
              child: Icon(event.icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          event.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _ActivityStatusPill(style: status),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${event.partner} · ${event.customer}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        event.amount,
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        event.commission,
                        style: TextStyle(
                          color: status.color,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        event.time,
                        style: const TextStyle(
                          color: Color(0xFF98A2B3),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityStatusPill extends StatelessWidget {
  final _ActivityStatusStyle style;

  const _ActivityStatusPill({required this.style});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        style.label,
        style: TextStyle(
          color: style.color,
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ActivityStatusStyle {
  final String label;
  final Color color;

  const _ActivityStatusStyle(this.label, this.color);
}

_ActivityStatusStyle _activityStatusStyle(
  _ActivityStatus status,
  bool isSender,
) {
  switch (status) {
    case _ActivityStatus.confirmed:
      return const _ActivityStatusStyle('Validato', Color(0xFF12B76A));
    case _ActivityStatus.pending:
      return const _ActivityStatusStyle('Attesa', Color(0xFFF79009));
    case _ActivityStatus.commissionDue:
      return const _ActivityStatusStyle('Comm.', Color(0xFF0875FF));
    case _ActivityStatus.disputed:
      return const _ActivityStatusStyle('Alert', Color(0xFFF04438));
    case _ActivityStatus.waitingPartner:
      return const _ActivityStatusStyle('Partner', Color(0xFF7A5AF8));
  }
}

class _ActivityDetailSheet extends StatelessWidget {
  final _ActivityEvent event;
  final bool isSender;
  final VoidCallback onPrimaryAction;
  final VoidCallback onSecondaryAction;

  const _ActivityDetailSheet({
    required this.event,
    required this.isSender,
    required this.onPrimaryAction,
    required this.onSecondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final status = _activityStatusStyle(event.status, isSender);
    final needsAmount =
        event.status == _ActivityStatus.pending ||
        event.status == _ActivityStatus.waitingPartner;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 46,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD8DEE8),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: status.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(event.icon, color: status.color, size: 34),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.7,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event.id,
                        style: const TextStyle(
                          color: Color(0xFF667085),
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                _ActivityStatusPill(style: status),
              ],
            ),
            const SizedBox(height: 18),
            _ActivityDetailRow(label: 'Partner', value: event.partner),
            _ActivityDetailRow(label: 'Cliente', value: event.customer),
            _ActivityDetailRow(label: 'Valore cliente', value: event.amount),
            _ActivityDetailRow(label: 'Commissione', value: event.commission),
            _ActivityDetailRow(label: 'Tipo accordo', value: event.matchType),
            _ActivityDetailRow(label: 'Quando', value: event.time),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F7FF),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                event.note,
                style: const TextStyle(
                  color: Color(0xFF475467),
                  fontSize: 13.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _PressableScale(
                    onTap: onSecondaryAction,
                    child: Container(
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4F7FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Chat partner',
                        style: TextStyle(
                          color: Color(0xFF111827),
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _PressableScale(
                    onTap: onPrimaryAction,
                    child: Container(
                      height: 54,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: needsAmount
                            ? const Color(0xFF080A15)
                            : status.color,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        needsAmount
                            ? isSender
                                  ? 'Sollecita importo'
                                  : 'Inserisci importo'
                            : event.status == _ActivityStatus.disputed
                            ? 'Apri verifica'
                            : event.status == _ActivityStatus.commissionDue
                            ? 'Gestisci saldo'
                            : event.status == _ActivityStatus.confirmed
                            ? 'Vedi ricevuta'
                            : 'Gestisci',
                        style: TextStyle(
                          color: needsAmount
                              ? const Color(0xFFE8E5FF)
                              : Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _ActivityDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF98A2B3),
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityEmptyState extends StatelessWidget {
  final bool isSender;
  final VoidCallback onTap;

  const _ActivityEmptyState({required this.isSender, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
        ),
        child: Column(
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              color: isSender ? Colors.white : const Color(0xFFE8E5FF),
              size: 42,
            ),
            const SizedBox(height: 12),
            Text(
              'Nessun movimento qui',
              style: TextStyle(
                color: isSender ? Colors.white : const Color(0xFFE8E5FF),
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tocca per tornare alla vista completa. Quando non ci sono movimenti, Affy mostrerà suggerimenti utili invece di una pagina vuota.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                              PLACEHOLDER PAGES                             */
/* -------------------------------------------------------------------------- */
