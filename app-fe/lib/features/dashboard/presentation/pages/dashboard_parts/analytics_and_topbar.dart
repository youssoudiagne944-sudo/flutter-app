part of '../dashboard_page.dart';

class _AnalyticsDockSheet extends StatelessWidget {
  final bool isSender;
  final VoidCallback onOpenActivity;
  final VoidCallback onOpenAffyliate;

  const _AnalyticsDockSheet({
    required this.isSender,
    required this.onOpenActivity,
    required this.onOpenAffyliate,
  });

  @override
  Widget build(BuildContext context) {
    // Sheet unico per Sender e Receiver: cambiano copy e palette, non la
    // struttura. Questo evita due analytics divergenti da mantenere.
    final bg = isSender ? Colors.white : const Color(0xFF080A15);
    final textColor = isSender ? const Color(0xFF111827) : Colors.white;
    final muted = isSender ? const Color(0xFF667085) : const Color(0xFFE8E5FF);
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(
          color: isSender
              ? Colors.white.withValues(alpha: 0.80)
              : const Color(0xFF9188FF).withValues(alpha: 0.42),
        ),
        boxShadow: [
          BoxShadow(
            color: isSender
                ? Colors.black.withValues(alpha: 0.18)
                : const Color(0xFF9188FF).withValues(alpha: 0.20),
            blurRadius: 34,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 5,
                decoration: BoxDecoration(
                  color: isSender
                      ? const Color(0xFFD8DEE8)
                      : const Color(0xFF9188FF).withValues(alpha: 0.48),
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
                      color: accent.withValues(alpha: isSender ? 0.12 : 0.18),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(
                      Icons.analytics_rounded,
                      color: accent,
                      size: 34,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isSender ? 'Analytics Sender' : 'Analytics Receiver',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.7,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isSender
                              ? 'Performance dei clienti inviati.'
                              : 'Performance dei clienti ricevuti.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: muted,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _AnalyticsCloseButton(isSender: isSender),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _AnalyticsMetricCard(
                      label: isSender ? 'Clienti mossi' : 'Clienti ricevuti',
                      value: '0',
                      delta: '0%',
                      isSender: isSender,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AnalyticsMetricCard(
                      label: 'Conversione',
                      value: '0%',
                      delta: '0%',
                      isSender: isSender,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _AnalyticsMetricCard(
                      label: isSender ? 'Commissioni' : 'Valore generato',
                      value: '€0',
                      delta: '0%',
                      isSender: isSender,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AnalyticsMetricCard(
                      label: 'AffyRating',
                      value: '50',
                      delta: 'new',
                      isSender: isSender,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _AnalyticsPaymentPanel(
                key: ValueKey('analytics-payments-$isSender'),
                isSender: isSender,
                accent: isSender
                    ? const Color(0xFF0875FF)
                    : const Color(0xFF6257F6),
                iban: 'IT00 X000 0000 0000 0000 0000 000',
                receiverDueCents: 0,
                senderCreditCents: 0,
                generatedCents: 0,
              ),
              const SizedBox(height: 14),
              _AnalyticsFlowPreview(isSender: isSender),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _PressableScale(
                      onTap: onOpenAffyliate,
                      child: Container(
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSender
                              ? const Color(0xFFF4F7FF)
                              : const Color(0xFF16182A),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSender
                                ? const Color(0xFFE2E8F0)
                                : const Color(
                                    0xFF9188FF,
                                  ).withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          'Apri Affyliate',
                          style: TextStyle(
                            color: textColor,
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
                      onTap: onOpenActivity,
                      child: Container(
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Apri Activity',
                          style: TextStyle(
                            color: isSender
                                ? Colors.white
                                : const Color(0xFF080A15),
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
      ),
    );
  }
}

class _AnalyticsMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String delta;
  final bool isSender;

  const _AnalyticsMetricCard({
    required this.label,
    required this.value,
    required this.delta,
    required this.isSender,
  });

  @override
  Widget build(BuildContext context) {
    // AffyRating parte da 50 come account nuovo: il badge "new" lo rende chiaro
    // senza sembrare un punteggio basso.
    final bg = isSender ? const Color(0xFFF4F7FF) : const Color(0xFF16182A);
    final textColor = isSender ? const Color(0xFF111827) : Colors.white;
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);
    final isNewRating = label == 'AffyRating' && value == '50';

    return Container(
      height: 88,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isSender
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF9188FF).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 22,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (isNewRating) ...[
                const SizedBox(width: 5),
                Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: _AffyNewPill(color: textColor),
                ),
              ],
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSender
                        ? const Color(0xFF667085)
                        : const Color(0xFFE8E5FF),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  delta,
                  style: TextStyle(
                    color: accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnalyticsCloseButton extends StatelessWidget {
  final bool isSender;

  const _AnalyticsCloseButton({required this.isSender});

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);

    return _PressableScale(
      onTap: () => Navigator.of(context).maybePop(),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isSender ? const Color(0xFFF4F7FF) : const Color(0xFF16182A),
          shape: BoxShape.circle,
          border: Border.all(
            color: isSender
                ? const Color(0xFFE2E8F0)
                : const Color(0xFF9188FF).withValues(alpha: 0.28),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSender ? 0.08 : 0.18),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(Icons.close_rounded, color: accent, size: 24),
      ),
    );
  }
}

class _AnalyticsFlowPreview extends StatelessWidget {
  final bool isSender;

  const _AnalyticsFlowPreview({required this.isSender});

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF0875FF) : const Color(0xFFE8E5FF);
    final textColor = isSender ? const Color(0xFF111827) : Colors.white;
    final muted = isSender ? const Color(0xFF667085) : const Color(0xFFDDD9FF);

    final steps = isSender
        ? ['Invio', 'Attesa QR', 'Conferma', 'Commissione']
        : ['Arrivo', 'Scanner', 'Prezzo', 'Saldo'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isSender ? const Color(0xFFF4F7FF) : const Color(0xFF16182A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isSender
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF9188FF).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Flusso ramificato',
            style: TextStyle(
              color: textColor,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isSender
                ? 'Ogni cliente inviato attraversa stati tracciabili.'
                : 'Ogni cliente ricevuto viene validato e monetizzato.',
            style: TextStyle(
              color: muted,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              for (int i = 0; i < steps.length; i++) ...[
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: 27,
                        height: 27,
                        decoration: BoxDecoration(
                          color: i == 0
                              ? accent
                              : accent.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              color: i == 0
                                  ? isSender
                                        ? Colors.white
                                        : const Color(0xFF080A15)
                                  : accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        steps[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor.withValues(alpha: 0.82),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                if (i != steps.length - 1)
                  Container(
                    width: 12,
                    height: 1.5,
                    color: accent.withValues(alpha: 0.35),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _WorkspaceHeaderGlass extends StatelessWidget {
  final bool isSender;
  final Widget child;

  const _WorkspaceHeaderGlass({required this.isSender, required this.child});

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    // Header separato dal contenuto scrollabile: il blur copre status bar e
    // switch senza tagliare le card che passano dietro.
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
        child: Container(
          height: topInset + 82,
          padding: EdgeInsets.only(top: topInset + 8, bottom: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isSender
                  ? [
                      Colors.white.withValues(alpha: 0.020),
                      Colors.white.withValues(alpha: 0.014),
                      Colors.white.withValues(alpha: 0.000),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.018),
                      const Color(0xFF070A13).withValues(alpha: 0.040),
                      const Color(0xFF070A13).withValues(alpha: 0.000),
                    ],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _TopWorkspaceSwitch extends StatelessWidget {
  final AffyWorkspaceMode mode;
  final ValueChanged<AffyWorkspaceMode> onChanged;
  final double affyRating;
  final VoidCallback onStatsTap;
  final VoidCallback onInviteTap;

  const _TopWorkspaceSwitch({
    required this.mode,
    required this.onChanged,
    required this.affyRating,
    required this.onStatsTap,
    required this.onInviteTap,
  });

  @override
  Widget build(BuildContext context) {
    // Questo switch e la fonte visiva del ruolo corrente. Il cambio ruolo resta
    // nello shell, cosi ogni tab mantiene la propria posizione.
    final isSender = mode == AffyWorkspaceMode.sender;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        children: [
          _TopProfileButton(isSender: isSender, onTap: onInviteTap),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  height: 54,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isSender
                        ? Colors.white.withValues(alpha: 0.18)
                        : const Color(0xFF06110B).withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isSender
                          ? Colors.white.withValues(alpha: 0.48)
                          : const Color(0xFF9188FF).withValues(alpha: 0.55),
                      width: 1.3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isSender
                            ? Colors.black.withValues(alpha: 0.08)
                            : const Color(0xFF9188FF).withValues(alpha: 0.16),
                        blurRadius: isSender ? 12 : 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        alignment: isSender
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: 0.5,
                          child: Container(
                            margin: const EdgeInsets.all(1),
                            decoration: BoxDecoration(
                              color: isSender
                                  ? Colors.white
                                  : const Color(0xFFE8E5FF),
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: isSender
                                      ? Colors.black.withValues(alpha: 0.12)
                                      : const Color(
                                          0xFF9188FF,
                                        ).withValues(alpha: 0.32),
                                  blurRadius: 16,
                                  offset: const Offset(0, 7),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _ModeSegment(
                              label: 'Receiver',
                              icon: Icons.south_east_rounded,
                              active: !isSender,
                              receiverLook: !isSender,
                              onTap: () =>
                                  onChanged(AffyWorkspaceMode.receiver),
                            ),
                          ),
                          Expanded(
                            child: _ModeSegment(
                              label: 'Sender',
                              icon: Icons.north_east_rounded,
                              active: isSender,
                              receiverLook: false,
                              onTap: () => onChanged(AffyWorkspaceMode.sender),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _TopStatsButton(isSender: isSender, onTap: onStatsTap),
        ],
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final bool receiverLook;
  final VoidCallback onTap;

  const _ModeSegment({
    required this.label,
    required this.icon,
    required this.active,
    required this.receiverLook,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeTextColor = receiverLook
        ? const Color(0xFF06110B)
        : const Color(0xFF111827);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          style: TextStyle(
            color: active ? activeTextColor : Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.2,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: active ? activeTextColor : Colors.white,
              ),
              const SizedBox(width: 6),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopProfileButton extends StatelessWidget {
  final bool isSender;
  final VoidCallback onTap;

  const _TopProfileButton({required this.isSender, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSender
                  ? Colors.white.withValues(alpha: 0.16)
                  : Colors.white.withValues(alpha: 0.10),
              boxShadow: [
                BoxShadow(
                  color: isSender
                      ? Colors.black.withValues(alpha: 0.08)
                      : const Color(0xFF9188FF).withValues(alpha: 0.14),
                  blurRadius: isSender ? 14 : 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              Icons.add_rounded,
              color: Colors.white.withValues(alpha: 0.96),
              size: 32,
            ),
          ),
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final bool isSender;
  final VoidCallback onTap;

  const _TopIconButton({
    required this.icon,
    required this.isSender,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isSender
                  ? Colors.white.withValues(alpha: 0.15)
                  : const Color(0xFF06110B).withValues(alpha: 0.62),
              shape: BoxShape.circle,
              border: Border.all(
                color: isSender
                    ? Colors.white.withValues(alpha: 0.38)
                    : const Color(0xFF9188FF).withValues(alpha: 0.40),
              ),
            ),
            child: Icon(
              icon,
              color: isSender ? Colors.white : const Color(0xFFE8E5FF),
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}

class _TopStatsButton extends StatelessWidget {
  final bool isSender;
  final VoidCallback onTap;

  const _TopStatsButton({required this.isSender, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _TopIconButton(
          icon: Icons.bar_chart_rounded,
          isSender: isSender,
          onTap: onTap,
        ),
        Positioned(
          right: -2,
          bottom: -3,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: isSender
                  ? const Color(0xFFD9FFE5)
                  : const Color(0xFFE8E5FF),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white),
            ),
            child: Row(
              children: [
                Text(
                  '0%',
                  style: TextStyle(
                    color: isSender
                        ? const Color(0xFF009E51)
                        : const Color(0xFF080A15),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Icon(
                  Icons.trending_up_rounded,
                  color: isSender
                      ? const Color(0xFF009E51)
                      : const Color(0xFF080A15),
                  size: 12,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SubordinateAccessSheet extends ConsumerStatefulWidget {
  final bool isSender;
  final ValueChanged<String> onMessage;

  const _SubordinateAccessSheet({
    required this.isSender,
    required this.onMessage,
  });

  @override
  ConsumerState<_SubordinateAccessSheet> createState() =>
      _SubordinateAccessSheetState();
}

class _SubordinateAccessSheetState
    extends ConsumerState<_SubordinateAccessSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  // Ruolo scelto qui, permessi risolti dal controller: la UI non decide quali
  // dati vedere, chiede solo la creazione del subordinato.
  SubordinateRole _selectedRole = SubordinateRole.receptionist;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();

    if (name.isEmpty || email.isEmpty || !email.contains('@')) {
      widget.onMessage('Inserisci nome ed email valida per il subordinato.');
      return;
    }

    HapticFeedback.mediumImpact();

    setState(() => _isSubmitting = true);
    // Passaggio unico verso il layer host: domani Clerk o backend possono
    // cambiare senza riscrivere il foglio.
    await ref
        .read(hostControllerProvider.notifier)
        .addSubordinate(fullName: name, email: email, role: _selectedRole);

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
      _nameController.clear();
      _emailController.clear();
    });

    widget.onMessage('Account subordinato aggiunto con ruolo ridotto.');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(hostControllerProvider);
    final staff = state.data?.subordinates ?? const <HostSubordinate>[];
    final accent = widget.isSender
        ? const Color(0xFF2F73F6)
        : const Color(0xFF6257F6);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 38,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8DEE8),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(21),
                    ),
                    child: Icon(Icons.add_rounded, color: accent, size: 34),
                  ),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Account subordinato',
                          style: TextStyle(
                            color: Color(0xFF101828),
                            fontSize: 24,
                            height: 1,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Aggiungi dipendenti e limita cosa possono vedere.',
                          style: TextStyle(
                            color: Color(0xFF667085),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _PressableScale(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F5FA),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF667085),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _SubordinateTextField(
                controller: _nameController,
                label: 'Nome dipendente',
                icon: Icons.person_rounded,
              ),
              const SizedBox(height: 10),
              _SubordinateTextField(
                controller: _emailController,
                label: 'Email invito',
                icon: Icons.mail_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              const Text(
                'Ruolo e permessi',
                style: TextStyle(
                  color: Color(0xFF101828),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              for (final role in SubordinateRole.values) ...[
                _SubordinateRoleCard(
                  role: role,
                  active: _selectedRole == role,
                  accent: accent,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedRole = role);
                  },
                ),
                const SizedBox(height: 9),
              ],
              const SizedBox(height: 8),
              _SubordinatePermissionPreview(
                role: _selectedRole,
                accent: accent,
              ),
              const SizedBox(height: 16),
              _PressableScale(
                onTap: _isSubmitting ? () {} : _submit,
                child: Container(
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.24),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.4,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_add_alt_1_rounded,
                              color: Colors.white,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Aggiungi subordinato',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Staff attivo',
                      style: TextStyle(
                        color: Color(0xFF101828),
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    '${staff.length}',
                    style: TextStyle(
                      color: accent,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (state.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (staff.isEmpty)
                const _SubordinateEmptyState()
              else
                for (final member in staff) ...[
                  _SubordinateMemberRow(
                    member: member,
                    accent: accent,
                    onRemove: () {
                      ref
                          .read(hostControllerProvider.notifier)
                          .removeSubordinate(member.id);
                      widget.onMessage('Subordinato rimosso.');
                    },
                  ),
                  const SizedBox(height: 9),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SubordinateTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;

  const _SubordinateTextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      scrollPadding: const EdgeInsets.only(bottom: 180),
      textInputAction: TextInputAction.next,
      style: const TextStyle(
        color: Color(0xFF101828),
        fontWeight: FontWeight.w900,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: Color(0xFF667085),
          fontWeight: FontWeight.w800,
        ),
        prefixIcon: Icon(icon, color: const Color(0xFF667085)),
        filled: true,
        fillColor: const Color(0xFFF4F7FF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(19),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(19),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(19),
          borderSide: const BorderSide(color: Color(0xFF2F73F6), width: 1.6),
        ),
      ),
    );
  }
}

class _SubordinateRoleCard extends StatelessWidget {
  final SubordinateRole role;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _SubordinateRoleCard({
    required this.role,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: active
              ? accent.withValues(alpha: 0.10)
              : const Color(0xFFF7F9FF),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(
            color: active ? accent : const Color(0xFFE2E8F0),
            width: active ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: active ? accent : Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                _roleIcon(role),
                color: active ? Colors.white : accent,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role.label,
                    style: const TextStyle(
                      color: Color(0xFF101828),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _roleSubtitle(role),
                    style: const TextStyle(
                      color: Color(0xFF667085),
                      fontSize: 12,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              active ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: active ? accent : const Color(0xFFCBD5E1),
            ),
          ],
        ),
      ),
    );
  }

  IconData _roleIcon(SubordinateRole role) {
    return switch (role) {
      SubordinateRole.manager => Icons.admin_panel_settings_rounded,
      SubordinateRole.receptionist => Icons.qr_code_scanner_rounded,
      SubordinateRole.porter => Icons.door_front_door_rounded,
      SubordinateRole.housekeeper => Icons.cleaning_services_rounded,
    };
  }

  String _roleSubtitle(SubordinateRole role) {
    return switch (role) {
      SubordinateRole.manager => 'Vede operatività, activity e accordi.',
      SubordinateRole.receptionist => 'Scansiona QR e valida clienti.',
      SubordinateRole.porter => 'Vede solo arrivi e conferme essenziali.',
      SubordinateRole.housekeeper => 'Accesso minimo a task e stato cliente.',
    };
  }
}

class _SubordinatePermissionPreview extends StatelessWidget {
  final SubordinateRole role;
  final Color accent;

  const _SubordinatePermissionPreview({
    required this.role,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final permissions = switch (role) {
      SubordinateRole.manager => [
        'Activity',
        'Affy',
        'QR',
        'Pagamenti parziali',
      ],
      SubordinateRole.receptionist => ['QR scan', 'Attesa', 'Validati'],
      SubordinateRole.porter => ['Arrivi', 'QR scan', 'Nessun fatturato'],
      SubordinateRole.housekeeper => [
        'Task',
        'Stato cliente',
        'Nessun dato money',
      ],
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1220),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cosa vedrà',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final permission in permissions)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: accent.withValues(alpha: 0.24)),
                  ),
                  child: Text(
                    permission,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubordinateMemberRow extends StatelessWidget {
  final HostSubordinate member;
  final Color accent;
  final VoidCallback onRemove;

  const _SubordinateMemberRow({
    required this.member,
    required this.accent,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.person_rounded, color: accent),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF101828),
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${member.role.label} · ${member.email}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF667085),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded),
            color: const Color(0xFF667085),
          ),
        ],
      ),
    );
  }
}

class _SubordinateEmptyState extends StatelessWidget {
  const _SubordinateEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Text(
        'Nessun dipendente aggiunto. Il primo invito crea una vista con meno dati e meno permessi.',
        style: TextStyle(
          color: Color(0xFF667085),
          height: 1.3,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                BOTTOM NAV                                  */
/* -------------------------------------------------------------------------- */

class _PopFrameBottomBar extends StatelessWidget {
  final bool isSender;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const _PopFrameBottomBar({
    required this.isSender,
    required this.selectedIndex,
    required this.onChanged,
  });

  List<_NavItem> get items {
    return const [
      _NavItem('Home', Icons.home_outlined, Icons.home_rounded),
      _NavItem('Affy', Icons.handshake_outlined, Icons.handshake_rounded),
      _NavItem(
        'Activity',
        Icons.space_dashboard_outlined,
        Icons.space_dashboard_rounded,
      ),
      _NavItem('Profile', Icons.person_outline_rounded, Icons.person_rounded),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Quattro destinazioni fisse. Le azioni veloci stanno fuori dalla bar per
    // non mischiare navigazione e operazioni di ruolo.
    final navItems = items;
    final activeColor = isSender
        ? const Color(0xFF2F73F6)
        : const Color(0xFF6257F6);
    final inactiveColor = isSender
        ? const Color(0xFF4B5870)
        : Colors.white.withValues(alpha: 0.58);
    final activeTextColor = isSender ? const Color(0xFF0B1220) : Colors.white;

    return SizedBox(
      height: 88,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            top: 10,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: isSender ? 0.18 : 0.42,
                    ),
                    blurRadius: 34,
                    offset: const Offset(0, 18),
                  ),
                  BoxShadow(
                    color: activeColor.withValues(
                      alpha: isSender ? 0.14 : 0.24,
                    ),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            top: 10,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 38, sigmaY: 38),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: isSender
                        ? Colors.white.withValues(alpha: 0.74)
                        : const Color(0xFF101828).withValues(alpha: 0.50),
                    border: Border.all(
                      color: Colors.white.withValues(
                        alpha: isSender ? 0.86 : 0.26,
                      ),
                      width: 1.2,
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isSender
                          ? [
                              Colors.white.withValues(alpha: 0.96),
                              const Color(0xFFDDEBFF).withValues(alpha: 0.62),
                              Colors.white.withValues(alpha: 0.54),
                            ]
                          : [
                              Colors.white.withValues(alpha: 0.18),
                              const Color(0xFF6257F6).withValues(alpha: 0.16),
                              const Color(0xFF050713).withValues(alpha: 0.62),
                            ],
                    ),
                  ),
                  child: Row(
                    children: [
                      for (int i = 0; i < navItems.length; i++)
                        Expanded(
                          child: _NavButton(
                            activeColor: activeColor,
                            activeTextColor: activeTextColor,
                            inactiveColor: inactiveColor,
                            item: navItems[i],
                            active: selectedIndex == i,
                            isSender: isSender,
                            onTap: () => onChanged(i),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final Color activeColor;
  final Color activeTextColor;
  final Color inactiveColor;
  final _NavItem item;
  final bool active;
  final bool isSender;
  final VoidCallback onTap;

  const _NavButton({
    required this.activeColor,
    required this.activeTextColor,
    required this.inactiveColor,
    required this.item,
    required this.active,
    required this.isSender,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        scale: active ? 1.0 : 0.95,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: active ? 46 : 34,
              height: active ? 39 : 34,
              decoration: BoxDecoration(
                color: active ? activeColor : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: activeColor.withValues(alpha: 0.30),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                active ? item.activeIcon : item.icon,
                color: active ? Colors.white : inactiveColor,
                size: active ? 23 : 22,
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 16,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: active ? activeTextColor : inactiveColor,
                    fontSize: active ? 11.5 : 10.8,
                    fontWeight: active ? FontWeight.w900 : FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavItem(this.label, this.icon, this.activeIcon);
}

class _BottomQuickActionButton extends StatelessWidget {
  final bool isSender;
  final VoidCallback onTap;

  const _BottomQuickActionButton({required this.isSender, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = isSender ? const Color(0xFF2F73F6) : const Color(0xFF6257F6);
    final icon = isSender
        ? Icons.storefront_rounded
        : Icons.qr_code_scanner_rounded;

    return _PressableScale(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 34, sigmaY: 34),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: isSender ? 0.82 : 0.72),
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: isSender ? 0.92 : 0.80),
                  accent.withValues(alpha: isSender ? 0.18 : 0.24),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.34),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* -------------------------------------------------------------------------- */
/*                                  ATOMS                                     */
/* -------------------------------------------------------------------------- */
